// Reads the temporary Blob token from stdin; never stores it in the repository.
import { createReadStream } from 'node:fs';
import { pathToFileURL } from 'node:url';
import readline from 'node:readline';
if (process.stdin.isTTY) process.stdin.setRawMode(true);
const lines = readline.createInterface({ input: process.stdin, terminal: false });
const token = await new Promise(resolve => lines.once('line', resolve));
lines.close();
if (process.stdin.isTTY) process.stdin.setRawMode(false);
const modulePath = process.env.BRICK_BLOB_MODULE;
if (!token || !modulePath) throw new Error('Upload configuration missing');
const { put } = await import(pathToFileURL(modulePath).href);
const result = await put('BrickRush-Windows-Atualizacao.zip', createReadStream('build/BrickRush-Windows-Atualizacao.zip'), {
  token, access: 'public', multipart: true, addRandomSuffix: true,
  contentType: 'application/zip'
});
console.log(JSON.stringify({ url: result.url, downloadUrl: result.downloadUrl }));
