(() => {
  'use strict';

  const DB_NAME = 'laporan-muatan-pro';
  const STORE = 'trips';

  function parseWeightToKg(value, assumeKg = false) {
    const raw = String(value ?? '').trim();
    if (!raw) return raw;

    const match = raw.match(/^([0-9][0-9.,]*)\s*(kg|kilogram|ton|tonase|t)?\b(.*)$/i);
    if (!match) return raw;

    const numberText = match[1];
    const unit = (match[2] || '').toLowerCase();
    const suffix = (match[3] || '').trim();
    let normalized = numberText;

    if (normalized.includes(',') && normalized.includes('.')) {
      normalized = normalized.replace(/\./g, '').replace(',', '.');
    } else if (normalized.includes(',')) {
      normalized = normalized.replace(',', '.');
    } else if (/\.\d{3}$/.test(normalized)) {
      normalized = normalized.replace(/\./g, '');
    }

    const amount = Number(normalized);
    if (!Number.isFinite(amount) || amount < 0) return raw;

    const isTon = ['ton', 'tonase', 't'].includes(unit);
    if (!isTon && !unit && !assumeKg) return raw;

    const kg = Math.round(isTon ? amount * 1000 : amount);
    return String(kg) + ' kg' + (suffix ? ' ' + suffix : '');
  }

  function migrateStoredTrips() {
    return new Promise((resolve, reject) => {
      const request = indexedDB.open(DB_NAME, 1);
      request.onerror = () => reject(request.error);
      request.onsuccess = () => {
        const db = request.result;
        if (!db.objectStoreNames.contains(STORE)) {
          db.close();
          resolve(0);
          return;
        }

        const tx = db.transaction(STORE, 'readwrite');
        const store = tx.objectStore(STORE);
        const getAll = store.getAll();
        let changed = 0;

        getAll.onsuccess = () => {
          for (const trip of getAll.result || []) {
            if (!trip || trip.id === '__driver_profile__' || trip.quantity == null) continue;
            const converted = parseWeightToKg(trip.quantity);
            if (converted !== String(trip.quantity)) {
              trip.quantity = converted;
              trip.quantityUnit = 'kg';
              trip.weightUnitMigration = 'ton-to-kg-v1';
              store.put(trip);
              changed++;
            }
          }
        };

        tx.oncomplete = () => {
          db.close();
          resolve(changed);
        };
        tx.onerror = () => {
          db.close();
          reject(tx.error);
        };
        tx.onabort = () => {
          db.close();
          reject(tx.error || new Error('Migrasi berat dibatalkan'));
        };
      };
    });
  }

  function setupKgInput() {
    const input = document.getElementById('quantity');
    const label = input?.closest('.field')?.querySelector('label');
    if (!input || input.dataset.kgReady === '1') return;
    input.dataset.kgReady = '1';
    if (label) label.textContent = 'Berat muatan (kg)';
    input.placeholder = 'Contoh: 8000 kg';
    input.setAttribute('aria-label', 'Berat muatan dalam kilogram');

    const normalizeNewValue = () => {
      const value = input.value.trim();
      if (!value) return;
      const converted = parseWeightToKg(value, true);
      input.value = converted;
    };
    input.addEventListener('blur', normalizeNewValue);
    input.addEventListener('change', normalizeNewValue);

    const form = document.getElementById('tripForm');
    form?.addEventListener('submit', normalizeNewValue, true);
  }

  function start() {
    setupKgInput();
    migrateStoredTrips()
      .then(changed => {
        if (changed) {
          try { if (typeof refresh === 'function') refresh(); } catch (_) {}
          const toast = document.getElementById('toast');
          if (toast) {
            toast.textContent = changed + ' data berat lama berhasil dikonversi ke kg.';
            toast.classList.add('show');
            setTimeout(() => toast.classList.remove('show'), 3500);
          }
        }
      })
      .catch(error => console.error('Migrasi berat ke kg gagal:', error));
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start, { once: true });
  } else {
    start();
  }
})();