'use strict';
const $ = id => document.getElementById(id);
let applied = { tracking: '', status: '' }, page = 1, hasMore = false, busy = false;
let requestSequence = 0;
function updatePaging() {
  $('page').textContent = `Page ${page}`;
  $('previous').disabled = busy || page <= 1;
  $('next').disabled = busy || !hasMore;
}
$('filters').addEventListener('submit', e => {
  e.preventDefault();
  const tracking = $('tracking').value.trim().toUpperCase();
  const invalid = tracking !== '' && !/^[A-Z0-9-]{1,24}$/.test(tracking);
  $('tracking-error').hidden = !invalid;
  $('tracking-error').textContent = invalid ? 'Use 1–24 letters, numbers or hyphens.' : '';
  if (invalid) { $('tracking').setAttribute('aria-invalid', 'true'); $('tracking').focus(); return; }
  $('tracking').removeAttribute('aria-invalid');
  applied = {tracking, status: $('status').value};
  page = 1; hasMore = false; $('rows').replaceChildren();
  load(1);
});
$('previous').addEventListener('click', () => load(page - 1));
$('next').addEventListener('click', () => load(page + 1));
async function load(targetPage) {
  const sequence = ++requestSequence;
  busy = true; updatePaging(); $('failure').textContent = ''; $('announcement').textContent = 'Loading scans.';
  try {
    const query = new URLSearchParams({...applied, page: String(targetPage)});
    const response = await fetch(`/api/scans?${query}`);
    if (!response.ok) throw new Error('Request failed');
    const data = await response.json();
    if (sequence !== requestSequence) return; // Ignore stale requests.
    const fragment = document.createDocumentFragment();
    for (const row of data.items) {
      const tr = document.createElement('tr');
      for (const value of [row.trackingNumber, row.facility, row.status, row.scannedAtUtc, row.exceptionReason ?? 'Not applicable']) {
        const td = document.createElement('td'); td.textContent = value; tr.append(td); // No HTML injection.
      }
      fragment.append(tr);
    }
    $('rows').replaceChildren(fragment); page = data.page; hasMore = data.hasMore;
    $('announcement').textContent = data.items.length ? `${data.items.length} scan events shown. Page ${page}.` : 'No scan events found.';
  } catch {
    if (sequence !== requestSequence) return;
    $('announcement').textContent = '';
    $('failure').textContent = 'Unable to load scan results. Please try again.';
  } finally {
    if (sequence === requestSequence) { busy = false; updatePaging(); }
  }
}
