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
import path from 'node:path'
import { fileURLToPath } from 'node:url'

// Usage: node maintenance/scripts/foreach-submodule.mjs [<command> [<arg>...]]
//
// Enumerate the submodules listed in `.gitmodules`, and display each of them
// as `(cd <relative path>; <command>)`. If a command is given, run it in the
// folder of each submodule, for example:
//
//   node maintenance/scripts/foreach-submodule.mjs xpm link
//
// All the arguments are passed to the command unchanged, so the script has
// no options of its own. A failure does not stop the loop; the failed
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

// Return the exit status.
const main = () => {
  const submodulePaths = listSubmodulePaths()
  if (submodulePaths.length === 0) {
    console.error('Error: no submodules found in .gitmodules.')
    return 1
  }

  const command = process.argv.slice(2)

  const failed = []
  for (const relativePath of submodulePaths) {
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

  return 0
}

try {
  process.exitCode = main()
} catch (err) {
  console.error(err.stderr?.trim() || err.message || err)
  process.exitCode = 2
}

// ----------------------------------------------------------------------------
