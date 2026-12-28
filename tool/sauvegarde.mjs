// Copie toute la base sur ce PC, ou la remet en place.
//   node tool/sauvegarde.mjs                              crée sauvegardes/<date>.json
//   node tool/sauvegarde.mjs --restaurer <fichier> --oui  réécrit les documents du fichier
// Utilise la connexion de firebase-tools. Avec FIRESTORE_EMULATOR_HOST, s'essaie
// sur l'émulateur. Les comptes de connexion (Firebase Auth) ne sont pas copiés.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';

const root = new URL('../', import.meta.url);
const require = createRequire(new URL('firestore-tests/package.json', root));
const { Client } = require('firebase-tools/lib/apiv2');
const { getGlobalDefaultAccount } = require('firebase-tools/lib/auth');
const { requireAuth } = require('firebase-tools/lib/requireAuth');

const emulator = process.env.FIRESTORE_EMULATOR_HOST;
const project = emulator ? 'demo-talents' : 'talent-local-3ea09';
if (!emulator) await requireAuth({ project, ...getGlobalDefaultAccount() });
const client = new Client({
  urlPrefix: emulator ? `http://${emulator}` : 'https://firestore.googleapis.com',
  apiVersion: 'v1',
  auth: !emulator,
});
const headers = emulator ? { Authorization: 'Bearer owner' } : {};
const base = `projects/${project}/databases/(default)/documents`;

/** Tous les documents sous [parent], sous-collections comprises. */
async function* documents(parent) {
  let page;
  do {
    const { body } = await client.request({
      method: 'POST', path: `/${parent}:listCollectionIds`, headers,
      body: { pageSize: 100, ...(page && { pageToken: page }) },
    });
    for (const id of body.collectionIds ?? []) yield* collection(parent, id);
    page = body.nextPageToken;
  } while (page);
}

async function* collection(parent, id) {
  let page;
  do {
    // showMissing : une fiche effacée peut avoir encore des photos.
    const { body } = await client.request({
      method: 'GET', path: `/${parent}/${id}`, headers,
      queryParams: { pageSize: 10, showMissing: true, ...(page && { pageToken: page }) },
    });
    for (const doc of body.documents ?? []) {
      if (doc.createTime) yield { path: doc.name.split('/documents/')[1], fields: doc.fields ?? {} };
      yield* documents(doc.name);
    }
    page = body.nextPageToken;
  } while (page);
}

const at = process.argv.indexOf('--restaurer');
if (at > 0) {
  const docs = JSON.parse(readFileSync(process.argv[at + 1], 'utf8'));
  if (!process.argv.includes('--oui')) {
    console.log(`${docs.length} documents seraient réécrits dans ${project}. Ajoutez --oui pour continuer.`);
    process.exit(1);
  }
  // 10 photos de 700 Ko tiennent dans la limite d'un envoi.
  for (let i = 0; i < docs.length; i += 10) {
    await client.request({
      method: 'POST', path: `/${base}:commit`, headers,
      body: { writes: docs.slice(i, i + 10).map(({ path, fields }) => ({ update: { name: `${base}/${path}`, fields } })) },
    });
  }
  console.log(`${docs.length} documents remis dans ${project}.`);
} else {
  const docs = [];
  for await (const doc of documents(base)) docs.push(doc);
  const folder = new URL('sauvegardes/', root);
  mkdirSync(folder, { recursive: true });
  const name = `${new Date().toISOString().slice(0, 16).replace(':', 'h')}.json`;
  writeFileSync(new URL(name, folder), JSON.stringify(docs));
  console.log(`${docs.length} documents copiés dans sauvegardes/${name}`);
}
process.exit(0);
