/*
 * This file is part of the µOS++ project (https://micro-os-plus.github.io/).
 * Copyright (c) 2026 Liviu Ionescu. All rights reserved.
 *
 * Permission to use, copy, modify, and/or distribute this software for any
 * purpose is hereby granted, under the terms of the MIT license.
 *
 * If a copy of the license was not distributed with this file, it can be
 * obtained from https://opensource.org/licenses/mit.
 */

// ----------------------------------------------------------------------------

import { execFileSync, spawnSync } from 'node:child_process'
import { existsSync, readFileSync } from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

// Usage: node maintenance/scripts/foreach-submodule.mjs
//          [-C <folder>]
//          [--has-npm-script=<script-name>]...
//          [--has-xpm-action=<action-name>]...
//          [--has-property=<property-path>]...
//          [--] [<command> [<arg>...]]
//
// Enumerate the submodules listed in `.gitmodules`, and display each of them
// as `(cd <relative path>; <command>)`. If a command is given, run it in the
// folder of each submodule, for example:
//
//   node maintenance/scripts/foreach-submodule.mjs xpm link
//
// The `-C <folder>` option changes the folder, as for `git` or `npm`: the
// filters and the command apply to `<folder>` of each submodule, and the
// submodules without it are skipped. The `<folder>` is relative to the
// submodule folder, and may have several levels, for example:
//
//   node maintenance/scripts/foreach-submodule.mjs -C tests npm run test
//
// The `--has-*` options filter the submodules:
//
// - `--has-npm-script=<script-name>` selects the submodules where
//   `package.json` exists and has a `scripts.<script-name>` property;
// - `--has-xpm-action=<action-name>` selects the submodules where
//   `package.json` exists and has a `xpack.actions.<action-name>` property;
// - `--has-property=<property-path>` selects the submodules where
//   `package.json` exists and has the property, given as a path of names
//   separated by dots, for example `xpack.minimumXpmRequired`.
//
// The `--has-*` options can be repeated, and a submodule must satisfy all of
// them.
//
// All these options must precede the command. The optional `--` ends them,
// and is needed only when the command itself starts with `-`; any other
// argument that starts with `--`, before the command, is reported as an
// unknown option, to catch misspelt options. All the other arguments,
// starting with the first one that is not one of the options, are passed to
// the command unchanged. A failure does not stop the loop; the failed
// submodules are listed at the end, and the exit status is 1.

// ----------------------------------------------------------------------------

const scriptDir = path.dirname(fileURLToPath(import.meta.url))
const topDir = path.resolve(scriptDir, '..', '..')

// ----------------------------------------------------------------------------

// Return the paths of the submodules, relative to the top folder, sorted.
const listSubmodulePaths = () => {
  let output
  try {
    output = execFileSync(
      'git',
      [
        'config',
        '--file',
        '.gitmodules',
        '--get-regexp',
        '^submodule\\..*\\.path$',
      ],
      { cwd: topDir, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] }
    )
  } catch {
    return [] // No .gitmodules, or no entries.
  }

  return output
    .split('\n')
    .map((line) => line.match(/^submodule\..+\.path (.+)$/))
    .filter((match) => match !== null)
    .map((match) => match[1])
    .sort()
}

// ----------------------------------------------------------------------------

// Return the list of the property names to look up in `package.json`.
const keysFor = (kind, name) => {
  switch (kind) {
    case 'has-npm-script':
      return ['scripts', name]
    case 'has-xpm-action':
      return ['xpack', 'actions', name]
    default:
      return name.split('.')
  }
}

// Parse the leading options; return the folder, the filters, and the
// command, or throw an Error with a message for the user.
const parseArguments = (args) => {
  const filters = []
  let folder
  let index = 0
  for (; index < args.length; ++index) {
    if (args[index] === '--') {
      ++index // The separator, the command follows.
      break
    }

    if (args[index] === '-C') {
      if (folder !== undefined) {
        throw new Error('-C can be given only once')
      }
      folder = args[++index]
      if (!folder) {
        throw new Error('-C: expected a folder')
      }
      continue
    }

    const match = args[index].match(
      /^--(has-npm-script|has-xpm-action|has-property)=(.*)$/
    )
    if (match === null) {
      if (args[index].startsWith('--')) {
        throw new Error(
          `Unknown option ${args[index]}; the options are -C <folder>, ` +
            '--has-npm-script=<script-name>, ' +
            '--has-xpm-action=<action-name>, and ' +
            '--has-property=<property-path> ' +
            '(use `--` before a command that starts with `--`)'
        )
      }
      break
    }

    const kind = match[1]
    const name = match[2]
    if (name === '' || name.split('.').includes('')) {
      throw new Error(`--${kind}=${name}: expected a name or property path`)
    }

    filters.push({
      option: `--${kind}=${name}`,
      keys: keysFor(kind, name),
    })
  }

  return { folder: folder ?? '.', filters, command: args.slice(index) }
}

// Return true if the submodule satisfies the filter, that is if
// `<runPath>/package.json` exists and has the property.
const matchesFilter = (runPath, filter) => {
  const packageJsonPath = path.join(topDir, runPath, 'package.json')
  let json
  try {
    json = JSON.parse(readFileSync(packageJsonPath, 'utf8'))
  } catch (err) {
    if (err.code !== 'ENOENT') {
      console.error(`Warning: ${packageJsonPath}: ${err.message}`)
    }
    return false
  }

  let node = json
  for (const key of filter.keys) {
    if (
      node === null ||
      typeof node !== 'object' ||
      !Object.hasOwn(node, key)
    ) {
      return false
    }
    node = node[key]
  }
  return true
}

// Return the exit status.
const main = () => {
  const { folder, filters, command } = parseArguments(process.argv.slice(2))

  const allPaths = listSubmodulePaths()
  if (allPaths.length === 0) {
    console.error('Error: no submodules found in .gitmodules.')
    return 1
  }

  // Evaluate the folder and the filters once, remembering why a submodule
  // is skipped.
  const selections = allPaths.map((relativePath) => {
    const runPath = path.join(relativePath, folder)
    let reason
    if (!existsSync(path.join(topDir, runPath))) {
      reason = `no folder ${folder}`
    } else {
      const unmatched = filters.find(
        (filter) => !matchesFilter(runPath, filter)
      )
      reason = unmatched && `no match for ${unmatched.option}`
    }
    return { relativePath, runPath, reason }
  })
  if (selections.every((selection) => selection.reason !== undefined)) {
    console.error(
      `Error: none of the ${allPaths.length} submodules matches the options.`
    )
    return 1
  }

  const failed = []
  for (const { relativePath, runPath, reason } of selections) {
    if (reason !== undefined) {
      console.log(`\n(skip ${relativePath}; ${reason})`)
      continue
    }

    const suffix = command.length > 0 ? `; ${command.join(' ')}` : ''
    console.log(`\n(cd ${runPath}${suffix})`)
    if (command.length === 0) {
      continue
    }

    const result = spawnSync(command[0], command.slice(1), {
      cwd: path.join(topDir, runPath),
      stdio: 'inherit',
    })
    if (result.error) {
      console.error(`Error: ${result.error.message}`)
      failed.push(runPath)
    } else if (result.status !== 0) {
      console.error(`Error: exit status ${result.status ?? result.signal}`)
      failed.push(runPath)
    }
  }

  console.log()

  if (failed.length > 0) {
    console.error(`Failed in ${failed.length} submodule(s):`)
    for (const relativePath of failed) {
      console.error(`- ${relativePath}`)
    }
    return 1
  }

  const scriptName = path.basename(fileURLToPath(import.meta.url))
  console.log(`'${scriptName} ${process.argv.slice(2).join(' ')}' done`)
  console.log()

  return 0
}

try {
  process.exitCode = main()
} catch (err) {
  console.error(err.stderr?.trim() || err.message || err)
  process.exitCode = 2
}

// ----------------------------------------------------------------------------
