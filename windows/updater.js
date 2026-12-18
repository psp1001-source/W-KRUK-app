// W.KRUK Marki — self-update for the Windows app.
// On every launch: read update.json from GitHub, and when it names a newer version,
// download that installer in the background, check its size and SHA-256, and run it
// silently (/S /NORUN) when the app quits. The next launch is the new version.
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { spawn } = require('child_process');

const REPO_RAW = 'https://raw.githubusercontent.com/psp1001-source/W-KRUK-app';
// The development branch first (new versions land there), then main.
const SOURCES = ['claude/wkruk-brand-search-ios-bskda8', 'main'].map((ref) => ({
  manifest: `${REPO_RAW}/${ref}/windows/update.json`,
  installer: `${REPO_RAW}/${ref}/windows/W.KRUK-Marki-Setup.exe`,
}));
const PREFIX = 'WKrukMarki-update-';

function compareVersions(a, b) {
  const pa = String(a).split('.').map((n) => parseInt(n, 10) || 0);
  const pb = String(b).split('.').map((n) => parseInt(n, 10) || 0);
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
    const d = (pa[i] || 0) - (pb[i] || 0);
    if (d) return d > 0 ? 1 : -1;
  }
  return 0;
}

function sha256File(file) {
  return new Promise((resolve, reject) => {
    const h = crypto.createHash('sha256');
    fs.createReadStream(file).on('data', (d) => h.update(d)).on('end', () => resolve(h.digest('hex'))).on('error', reject);
  });
}

function validManifest(m) {
  return m && typeof m.version === 'string' && /^\d+(\.\d+){1,3}$/.test(m.version)
    && /^[0-9a-f]{64}$/.test(m.sha256 || '') && Number.isInteger(m.size) && m.size > 1e6;
}

class Updater {
  /**
   * @param {object} o
   * @param {string} o.currentVersion
   * @param {string} o.downloadDir  where installers are kept between launches
   * @param {(url: string, init?: object) => Promise<Response>} o.fetch
   * @param {(msg: string) => void} [o.notify]  shows a short note in the app
   * @param {object[]} [o.sources]
   * @param {Function} [o.spawn]
   */
  constructor(o) {
    this.o = { sources: SOURCES, spawn, notify: () => {}, ...o };
    this.ready = null; // { version, file } once a verified installer is waiting
  }

  async fetchManifest() {
    for (const src of this.o.sources) {
      try {
        const res = await this.o.fetch(`${src.manifest}?t=${Date.now()}`, { cache: 'no-store' });
        if (!res.ok) continue;
        const m = await res.json();
        if (validManifest(m)) return { ...m, installer: src.installer };
      } catch { /* offline or blocked: try the next source */ }
    }
    return null;
  }

  fileFor(version) { return path.join(this.o.downloadDir, `${PREFIX}${version}.exe`); }

  /** Removes installers for this or older versions and unfinished downloads. */
  cleanup() {
    let names = [];
    try { names = fs.readdirSync(this.o.downloadDir); } catch { return; }
    for (const n of names) {
      if (!n.startsWith(PREFIX)) continue;
      const v = n.slice(PREFIX.length).replace(/\.exe(\.part)?$/, '');
      if (n.endsWith('.part') || compareVersions(v, this.o.currentVersion) <= 0) {
        try { fs.unlinkSync(path.join(this.o.downloadDir, n)); } catch {}
      }
    }
  }

  async download(m) {
    const file = this.fileFor(m.version);
    const part = `${file}.part`;
    const res = await this.o.fetch(`${m.installer}?v=${m.version}`, { cache: 'no-store' });
    if (!res.ok || !res.body) throw new Error(`HTTP ${res.status}`);
    const hash = crypto.createHash('sha256');
    const out = fs.createWriteStream(part);
    let size = 0;
    const reader = res.body.getReader();
    try {
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        size += value.length;
        if (size > m.size) throw new Error('too large');
        hash.update(value);
        if (!out.write(Buffer.from(value))) await new Promise((r) => out.once('drain', r));
      }
    } finally {
      await new Promise((r) => out.end(r));
    }
    if (size !== m.size || hash.digest('hex') !== m.sha256) {
      try { fs.unlinkSync(part); } catch {}
      throw new Error('checksum mismatch');
    }
    fs.renameSync(part, file);
    return file;
  }

  /** Checks for an update and downloads it. Never throws. */
  async check() {
    try {
      fs.mkdirSync(this.o.downloadDir, { recursive: true });
      this.cleanup();
      const m = await this.fetchManifest();
      if (!m || compareVersions(m.version, this.o.currentVersion) <= 0) return null;
      let file = this.fileFor(m.version);
      const have = fs.existsSync(file) && fs.statSync(file).size === m.size && (await sha256File(file)) === m.sha256;
      if (!have) file = await this.download(m);
      this.ready = { version: m.version, file };
      this.o.notify(`Pobrano nową wersję ${m.version}. Zainstaluje się sama po zamknięciu aplikacji.`);
      return this.ready;
    } catch {
      return null;
    }
  }

  /** Call when the app quits: runs the waiting installer silently, without relaunching. */
  installOnQuit() {
    if (!this.ready) return false;
    try {
      const child = this.o.spawn(this.ready.file, ['/S', '/NORUN'], { detached: true, stdio: 'ignore', windowsHide: true });
      child.unref();
      this.ready = null;
      return true;
    } catch {
      return false;
    }
  }
}

module.exports = { Updater, compareVersions, validManifest, SOURCES };
