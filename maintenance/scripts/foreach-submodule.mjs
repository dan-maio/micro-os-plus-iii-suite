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
import { readFileSync } from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

// Usage: node maintenance/scripts/foreach-submodule.mjs
//          [--has-npm-script=[<subfolder>#]<script-name>]...
//          [--has-xpm-action=[<subfolder>#]<action-name>]...
//          [--has-property=[<subfolder>#]<property-path>]...
//          [--] [<command> [<arg>...]]
//
// Enumerate the submodules listed in `.gitmodules`, and display each of them
// as `(cd <relative path>; <command>)`. If a command is given, run it in the
// folder of each submodule, for example:
//
//   node maintenance/scripts/foreach-submodule.mjs xpm link
//
// The options, which must precede the command, filter the submodules:
//
// - `--has-npm-script=[<subfolder>#]<script-name>` selects the submodules
//   where `<subfolder>/package.json` exists and has a `scripts.<script-name>`
//   property;
// - `--has-xpm-action=[<subfolder>#]<action-name>` selects the submodules
//   where `<subfolder>/package.json` exists and has a
//   `xpack.actions.<action-name>` property;
// - `--has-property=[<subfolder>#]<property-path>` selects the submodules
//   where `<subfolder>/package.json` exists and has the property, given as
//   a path of names separated by dots, for example `xpack.minimumXpmRequired`.
//
// The `<subfolder>` is relative to the submodule folder, and may have
// several levels; it is separated from the name by `#`, since `/` is the
// path separator, and `:` may be part of a script name. When it is missing,
// the `package.json` in the submodule folder itself is used, for example
// `--has-npm-script=test` or `--has-xpm-action=tests#test`. The options can
// be repeated, and a submodule must satisfy all of them.
//
// The optional `--` ends the options, and is needed only when the command
// itself starts with `--`; any other argument that starts with `--`, before
// the command, is reported as an unknown option, to catch misspelt options. All the other arguments, starting with the first
// one that is not one of the options, are passed to the command unchanged. A failure does not stop
// the loop; the failed submodules are listed at the end, and the exit
// status is 1.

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

// Parse the leading options; return the filters and the command, or throw
// an Error with a message for the user.
const parseArguments = (args) => {
  const filters = []
  let index = 0
  for (; index < args.length; ++index) {
    if (args[index] === '--') {
      ++index // The separator, the command follows.
      break
    }

    const match = args[index].match(
      /^--(has-npm-script|has-xpm-action|has-property)=(.*)$/
    )
    if (match === null) {
      if (args[index].startsWith('--')) {
        throw new Error(
          `Unknown option ${args[index]}; the options are ` +
            '--has-npm-script=[<subfolder>#]<script-name>, ' +
            '--has-xpm-action=[<subfolder>#]<action-name>, and ' +
            '--has-property=[<subfolder>#]<property-path> ' +
            '(use `--` before a command that starts with `--`)'
        )
      }
      break
    }

    const kind = match[1]
    const value = match[2]
    const separator = value.indexOf('#')
    const subfolder = separator < 0 ? '.' : value.slice(0, separator)
    const name = value.slice(separator + 1)
    if (subfolder === '' || name === '' || name.split('.').includes('')) {
      throw new Error(
        `--${kind}=${value}: expected [<subfolder>#]<name or property path>`
      )
    }

    filters.push({
      option: `--${kind}=${value}`,
      subfolder,
      keys: keysFor(kind, name),
    })
  }

  return { filters, command: args.slice(index) }
}

// Return true if the submodule satisfies the filter, that is if
// `<subfolder>/package.json` exists and has the property.
const matchesFilter = (relativePath, filter) => {
  const packageJsonPath = path.join(
    topDir,
    relativePath,
    filter.subfolder,
    'package.json'
  )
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
  const { filters, command } = parseArguments(process.argv.slice(2))

  const allPaths = listSubmodulePaths()
  if (allPaths.length === 0) {
    console.error('Error: no submodules found in .gitmodules.')
    return 1
  }

  // Evaluate the filters once, remembering the first one that fails.
  const selections = allPaths.map((relativePath) => ({
    relativePath,
    unmatched: filters.find((filter) => !matchesFilter(relativePath, filter)),
  }))
  if (selections.every((selection) => selection.unmatched !== undefined)) {
    console.error(
      `Error: none of the ${allPaths.length} submodules matches the filters.`
    )
    return 1
  }

  const failed = []
  for (const { relativePath, unmatched } of selections) {
    if (unmatched !== undefined) {
      console.log(`\n(skip ${relativePath}; no match for ${unmatched.option})`)
      continue
    }

    const suffix = command.length > 0 ? `; ${command.join(' ')}` : ''
    console.log(`\n(cd ${relativePath}${suffix})`)
    if (command.length === 0) {
      continue
    }

    const result = spawnSync(command[0], command.slice(1), {
      cwd: path.join(topDir, relativePath),
      stdio: 'inherit',
    })
    if (result.error) {
      console.error(`Error: ${result.error.message}`)
      failed.push(relativePath)
    } else if (result.status !== 0) {
      console.error(`Error: exit status ${result.status ?? result.signal}`)
      failed.push(relativePath)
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
