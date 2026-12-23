#!/usr/bin/env node
import { execFileSync } from 'node:child_process'
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const REPO = 'microsoft/fluentui-emoji'
const CATALOG = 'FreepassMobile/Resources/Assets.xcassets'
const lines = readFileSync('tools/fluent-emoji.txt', 'utf8').split('\n')
const words = (line) => line.split(/\s+/).filter(Boolean)
const tabs = lines.filter((line) => line.startsWith('tab:')).flatMap((line) => words(line.slice(4)))
const emoji = [...new Set(lines.filter((line) => !line.startsWith('tab:')).flatMap(words))]

const writeJSON = (path, value) => writeFileSync(path, JSON.stringify(value, null, 2) + '\n')
const info = { author: 'xcode', version: 1 }
const namespace = (name) => {
    mkdirSync(join(CATALOG, name), { recursive: true })
    writeJSON(join(CATALOG, name, 'Contents.json'), { info, properties: { 'provides-namespace': true } })
}

mkdirSync(CATALOG, { recursive: true })
writeJSON(join(CATALOG, 'Contents.json'), { info })
namespace('Fluent')
namespace('Tab')

const missing = emoji.filter((name) => !existsSync(join(CATALOG, 'Fluent', `${name}.imageset`, `${name}.png`)))
if (missing.length > 0) {
    const response = await fetch(`https://api.github.com/repos/${REPO}/git/trees/main?recursive=1`)
    const { tree, message } = await response.json()
    if (!tree) {
        throw new Error(`Couldn't list ${REPO}: ${message}`)
    }
    const paths = new Map()
    for (const { path } of tree) {
        const match = path.match(/\/(?:Default\/)?3D\/([a-z0-9_-]+?)_3d(?:_default)?\.png$/)
        if (match && !paths.has(match[1])) {
            paths.set(match[1], path)
        }
    }
    const unknown = missing.filter((name) => !paths.has(name))
    if (unknown.length > 0) {
        throw new Error(`Not Fluent emoji names: ${unknown.join(', ')}`)
    }
    await Promise.all(missing.map(async (name) => {
        const path = paths.get(name).split('/').map(encodeURIComponent).join('/')
        const image = await fetch(`https://cdn.jsdelivr.net/gh/${REPO}@main/${path}`)
        if (!image.ok) {
            throw new Error(`${name}: HTTP ${image.status}`)
        }
        const folder = join(CATALOG, 'Fluent', `${name}.imageset`)
        mkdirSync(folder, { recursive: true })
        const file = join(folder, `${name}.png`)
        writeFileSync(file, Buffer.from(await image.arrayBuffer()))
        execFileSync('sips', ['-Z', '256', file], { stdio: 'ignore' })
        try {
            execFileSync('pngquant', ['--quality', '80-95', '--strip', '--force', '--output', file, file])
        } catch (error) {
            if (![98, 99].includes(error.status)) {
                throw error
            }
        }
        writeJSON(join(folder, 'Contents.json'), {
            images: [{ filename: `${name}.png`, idiom: 'universal' }],
            info,
        })
    }))
}

for (const name of tabs) {
    const folder = join(CATALOG, 'Tab', `${name}.imageset`)
    mkdirSync(folder, { recursive: true })
    const images = [2, 3].map((scale) => {
        const filename = `${name}@${scale}x.png`
        copyFileSync(join(CATALOG, 'Fluent', `${name}.imageset`, `${name}.png`), join(folder, filename))
        execFileSync('sips', ['-Z', String(28 * scale), join(folder, filename)], { stdio: 'ignore' })
        return { filename, idiom: 'universal', scale: `${scale}x` }
    })
    writeJSON(join(folder, 'Contents.json'), {
        images: [{ idiom: 'universal', scale: '1x' }, ...images],
        info,
        properties: { 'template-rendering-intent': 'original' },
    })
}
