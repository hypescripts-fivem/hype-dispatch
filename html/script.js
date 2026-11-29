const container = document.getElementById('alerts');

// Locales from the client (action 'locales', sent once before the first message): flat ('a.b') or nested keys
let locales = {};

const lookup = (key) => {
    if (typeof locales[key] === 'string') return locales[key];
    const value = key.split('.').reduce((node, part) => (node && typeof node === 'object' ? node[part] : undefined), locales);
    return typeof value === 'string' ? value : undefined;
};

// Same placeholders as ox_lib locale(): %s / %d filled in order, %% is a literal %. Missing key -> the key itself.
function t(key, ...args) {
    const value = lookup(key);
    if (value === undefined) return key;

    let index = 0;
    return value.replace(/%%|%[sd]/g, (match) => {
        if (match === '%%') return '%';
        if (index >= args.length) return match;
        const arg = args[index++];
        return match === '%d' ? String(Math.floor(Number(arg))) : String(arg);
    });
}

const ICONS = {
    crosshair: '<circle cx="12" cy="12" r="10"/><path d="M22 12h-4M6 12H2M12 6V2M12 22v-4"/>',
    car: '<path d="M19 17h2c.6 0 1-.4 1-1v-3c0-.9-.7-1.7-1.5-1.9C18.7 10.6 16 10 16 10s-1.3-1.4-2.2-2.3c-.5-.4-1.1-.7-1.8-.7H5c-.6 0-1.1.4-1.4.9l-1.4 2.9A3.7 3.7 0 0 0 2 12v4c0 .6.4 1 1 1h2"/><circle cx="7" cy="17" r="2"/><path d="M9 17h6"/><circle cx="17" cy="17" r="2"/>',
    key: '<path d="m15.5 7.5 2.3 2.3a1 1 0 0 0 1.4 0l2.1-2.1a1 1 0 0 0 0-1.4L19 4"/><path d="m21 2-9.6 9.6"/><circle cx="7.5" cy="15.5" r="5.5"/>',
    fist: '<path d="M18 11V6a2 2 0 0 0-2-2a2 2 0 0 0-2 2"/><path d="M14 10V4a2 2 0 0 0-2-2a2 2 0 0 0-2 2v2"/><path d="M10 10.5V6a2 2 0 0 0-2-2a2 2 0 0 0-2 2v8"/><path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.86-5.99-2.34l-3.6-3.6a2 2 0 0 1 2.83-2.82L7 15"/>',
    fire: '<path d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z"/>',
    heart: '<path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z"/><path d="M3.22 12H9.5l.5-1 2 4.5 2-7 1.5 3.5h5.27"/>',
    shield: '<path d="M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z"/><path d="M12 8v4"/><path d="M12 16h.01"/>',
    phone: '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72 12.84 12.84 0 0 0 .7 2.81 2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45 12.84 12.84 0 0 0 2.81.7A2 2 0 0 1 22 16.92z"/>',
    siren: '<path d="M7 18v-6a5 5 0 1 1 10 0v6"/><path d="M5 21a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-1a2 2 0 0 0-2-2H7a2 2 0 0 0-2 2z"/><path d="M21 12h1"/><path d="M18.5 4.5 18 5"/><path d="M2 12h1"/><path d="M12 2v1"/><path d="m4.93 4.93.71.71"/>',
    user: '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
    gun: '<path d="M3 10h15l3-3v3l-3 3H9l-1 4H5l1-4H3z"/>',
    message: '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
    pin: '<path d="M20 10c0 4.993-5.539 10.193-7.399 11.799a1 1 0 0 1-1.202 0C9.539 20.193 4 14.993 4 10a8 8 0 0 1 16 0"/><circle cx="12" cy="10" r="3"/>',
    info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>',
};

const TYPES = {
    shooting: { icon: 'crosshair', tone: '#f87171' },
    driveby: { icon: 'crosshair', tone: '#fb923c' },
    melee: { icon: 'fist', tone: '#fbbf24' },
    theft: { icon: 'key', tone: '#facc15' },
    carjack: { icon: 'car', tone: '#fb923c' },
    explosion: { icon: 'fire', tone: '#f97316' },
    persondown: { icon: 'heart', tone: '#f87171' },
    officerdown: { icon: 'shield', tone: '#ef4444' },
    call911: { icon: 'phone', tone: '#60a5fa' },
    call911ems: { icon: 'phone', tone: '#f87171' },
};

const COLORS = {
    black: '#111', white: '#f5f5f5', silver: '#a3a3a3', grey: '#6b7280', red: '#dc2626', orange: '#ea580c', yellow: '#eab308',
    gold: '#ca8a04', green: '#16a34a', blue: '#2563eb', purple: '#7c3aed', pink: '#ec4899', brown: '#78350f', beige: '#d6c7a1',
};

// Colour names arrive translated (colors.<name>), so swatches match both the English and the translated name
let colorNames = {};

function setLocales(data) {
    locales = data && typeof data === 'object' ? data : {};
    colorNames = {};
    Object.entries(COLORS).forEach(([name, hex]) => {
        colorNames[name] = hex;
        colorNames[t(`colors.${name}`).toLowerCase()] = hex;
    });
}

setLocales({});

const icon = (name) =>
    `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICONS[name] || ICONS.info}</svg>`;

const escape = (text) => String(text ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

const hexToRgba = (hex, alpha) => {
    const value = hex.replace('#', '');
    const [r, g, b] = [0, 2, 4].map((i) => parseInt(value.slice(i, i + 2), 16));
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
};

function chip(line) {
    if (line.plate) {
        const [plate, ...rest] = String(line.text).split(' ');
        return `<span class="chip"><b class="plate">${escape(plate)}</b><span>${escape(rest.join(' '))}</span></span>`;
    }
    if (line.icon === 'palette') {
        const dots = String(line.text)
            .split('/')
            .map((name) => colorNames[name.trim().toLowerCase()])
            .filter(Boolean)
            .map((color) => `<i class="swatch" style="background:${color}"></i>`)
            .join('');
        return `<span class="chip">${dots || icon('info')}<span>${escape(line.text)}</span></span>`;
    }

    const wide = String(line.text).length > 34;
    return `<span class="chip${wide ? ' wide' : ''}">${icon(line.icon === 'globe' ? 'pin' : line.icon)}<span>${escape(line.text)}</span></span>`;
}

const formatDistance = (meters) => (meters >= 1000 ? t('ui.distance-km', (meters / 1000).toFixed(1)) : t('ui.distance-m', meters));

function remove(slot) {
    if (!slot.isConnected || slot.dataset.leaving) return;
    slot.dataset.leaving = '1';
    slot.firstElementChild.classList.add('leaving');
    setTimeout(() => slot.classList.add('collapsed'), 250);
    setTimeout(() => slot.remove(), 700);
}

function show(alert, duration, max, key) {
    const type = TYPES[alert.type] || { icon: alert.channel === 'ems' ? 'heart' : 'siren', tone: alert.channel === 'ems' ? '#f87171' : '#60a5fa' };
    const time = new Date().toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });

    const slot = document.createElement('div');
    slot.className = 'slot';
    slot.dataset.id = alert.id;
    slot.innerHTML = `
        <div class="alert ${alert.channel === 'ems' ? 'ems' : 'leo'}${alert.important ? ' important' : ''}">
            <div class="body">
                <div class="badge" style="--tone:${type.tone};--tone-bg:${hexToRgba(type.tone, 0.16)}">${icon(type.icon)}</div>
                <div class="main">
                    <div class="head">
                        <span class="code">${escape(alert.code)}</span>
                        <span class="title">${escape(alert.title)}</span>
                        <span class="time">${time}</span>
                    </div>
                    <div class="where">
                        ${icon('pin')}
                        <span class="street">${escape(alert.street || t('ui.unknown-location'))}</span>
                        ${typeof alert.distance === 'number' ? `<span class="distance">${formatDistance(alert.distance)}</span>` : ''}
                    </div>
                    ${alert.lines && alert.lines.length ? `<div class="chips">${alert.lines.map(chip).join('')}</div>` : ''}
                </div>
            </div>
            <div class="foot">
                <span class="channel">${escape(alert.channel === 'ems' ? t('ui.ems') : t('ui.police'))}</span>
                ${key ? `<span class="respond"><span class="key">${escape(key)}</span><span class="respond-text">${escape(t('ui.respond'))}</span></span>` : ''}
            </div>
            <div class="timer"></div>
        </div>
    `;

    container.querySelectorAll('.alert:not(.responding) .respond').forEach((hint) => hint.remove());
    container.prepend(slot);

    [...container.querySelectorAll('.slot:not([data-leaving])')].slice(max || 5).forEach(remove);

    const card = slot.firstElementChild;
    const timer = card.querySelector('.timer');
    requestAnimationFrame(() =>
        requestAnimationFrame(() => {
            card.classList.add('shown');
            timer.animate([{ transform: 'scaleX(1)' }, { transform: 'scaleX(0)' }], { duration: duration || 8000, easing: 'linear', fill: 'forwards' });
        }),
    );

    setTimeout(() => remove(slot), duration || 8000);
}

function responding(id) {
    const slot = container.querySelector(`.slot[data-id="${id}"]`);
    if (!slot) return;
    const card = slot.firstElementChild;
    card.classList.add('responding');
    const foot = card.querySelector('.foot');
    const html = `<span class="respond"><span class="key">✓</span><span>${escape(t('ui.responding'))}</span></span>`;
    const hint = card.querySelector('.respond');
    if (hint) hint.outerHTML = html;
    else foot.insertAdjacentHTML('beforeend', html);
}

window.addEventListener('message', ({ data }) => {
    if (!data) return;
    if (data.action === 'locales') setLocales(data.locales);
    else if (data.action === 'alert') show(data.data, data.duration, data.max, data.key);
    else if (data.action === 'responding') responding(data.id);
});
