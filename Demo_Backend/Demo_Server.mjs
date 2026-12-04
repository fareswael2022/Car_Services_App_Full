import http from 'node:http';
import crypto from 'node:crypto';
import { URL } from 'node:url';

const PORT = Number(process.env.PORT || 3000);
const DEMO_PASSWORD = process.env.DEMO_PASSWORD || 'Demo@1234';

const PERMISSIONS = [
  ['workers.create', 'Add workers'], ['workers.update', 'Edit workers'], ['workers.deactivate', 'Deactivate workers'],
  ['workers.view', 'View workers'], ['workers.face.enroll', 'Enroll / reset worker face'],
  ['branches.manage', 'Manage branches and geofences'],
  ['attendance.checkin', 'Check in / out'], ['attendance.view', 'View attendance'], ['attendance.correct', 'Correct attendance'],
  ['orders.create', 'Create orders, add items, checkout'], ['orders.view', 'View orders'], ['orders.cancel', 'Cancel orders'],
  ['customers.view', 'View customers'], ['customers.create', 'Create / update customers'], ['customers.delete', 'Delete / merge customers'],
  ['catalog.manage', 'Manage services and prices'], ['tax.manage', 'Manage tax rates'],
  ['payments.record', 'Record payments'], ['payments.view', 'View payments'], ['finance.correct', 'Corrections / refunds'],
  ['reports.operations', 'Operations reports'], ['reports.finance', 'Finance reports'],
  ['accounting.manage', 'Confirm journal entries, corrections, lock months'], ['cash.close', 'Close the cash drawer'],
  ['data.import', 'Excel import'], ['data.export', 'Excel export'], ['roles.manage', 'Manage roles'],
  ['audit.view', 'View audit log'], ['settings.manage', 'Station settings'], ['support_access.grant', 'Grant support access'],
];

const ROLE_PERMS = {
  owner: PERMISSIONS.map(([c]) => c),
  branch_manager: ['workers.view', 'workers.update', 'attendance.checkin', 'attendance.view', 'attendance.correct', 'orders.create', 'orders.view', 'orders.cancel', 'customers.view', 'customers.create', 'payments.record', 'reports.operations', 'cash.close'],
  cashier: ['attendance.checkin', 'orders.view', 'customers.view', 'customers.create', 'payments.record', 'payments.view', 'cash.close'],
  worker: ['attendance.checkin', 'orders.create', 'orders.view', 'customers.view', 'customers.create', 'payments.record'],
  accountant: ['workers.view', 'orders.view', 'customers.view', 'payments.view', 'reports.finance', 'accounting.manage', 'cash.close', 'data.import', 'data.export', 'audit.view'],
};

const nowIso = () => new Date().toISOString();
const todayStr = () => new Date().toISOString().slice(0, 10);
const uid = (p) => `${p}_${crypto.randomBytes(6).toString('hex')}`;

function createStation(code, displayName, displayNameAr, branch1, branch2) {
  const b1 = { id: uid('br'), name: branch1, address: 'Shuwaikh Industrial Area, Kuwait', phone: '+965 2244 1001', receiptPrefix: code.slice(0, 3), isActive: true, version: 1, workers: 4, geofence: { lat: 29.3497, lng: 47.9432, radiusM: 120 }, warnings: [] };
  const b2 = { id: uid('br'), name: branch2, address: 'Salmiya Block 4, Kuwait', phone: '+965 2244 1002', receiptPrefix: code.slice(0, 3) + '2', isActive: true, version: 1, workers: 2, geofence: { lat: 29.3339, lng: 48.0761, radiusM: 120 }, warnings: [] };

  const mkWorker = (username, empCode, en, ar, title, role, branch, face = true, setup = false) => ({
    id: uid('usr'), username, employeeCode: empCode, fullNameEn: en, fullNameAr: ar, jobTitle: title, status: 'active',
    roles: [role], primaryBranch: { id: branch.id, name: branch.name }, faceEnrolled: face, lastLoginAt: nowIso(),
    version: 1, mustChangePassword: setup, locale: 'en', phone: '+965 9911 2233', whatsapp: '+965 9911 2233',
    employmentType: 'full_time', hireDate: '2025-01-15', assignedHoursPerDay: 8.0,
    branches: [{ id: branch.id, name: branch.name, isPrimary: true }], schedule: [], hasWorkerProfile: true,
    _needsSetup: setup,
  });

  const workers = [
    mkWorker('owner', 'EMP-001', 'Ahmed Al-Sabah', 'أحمد الصباح', 'Station Owner', 'owner', b1, true, false),
    mkWorker('karim.adel', 'EMP-002', 'Karim Adel', 'كريم عادل', 'Senior Technician', 'worker', b1, true, false),
    mkWorker('accountant', 'EMP-003', 'Noura Al-Mutairi', 'نورة المطيري', 'Finance Lead', 'accountant', b1, true, false),
    mkWorker('new.worker', 'EMP-004', 'Yousef Hasan', 'يوسف حسن', 'Junior Technician', 'worker', b2, false, true),
    mkWorker('tariq.ali', 'EMP-005', 'Tariq Ali', 'طارق علي', 'Brake Specialist', 'worker', b1, true, false),
    mkWorker('salem.k', 'EMP-006', 'Salem Khaled', 'سالم خالد', 'AC & Electrical', 'worker', b2, true, false),
  ];

  const services = [
    { id: uid('svc'), code: 'OIL-01', nameEn: 'Full Synthetic Oil Change', nameAr: 'تغيير زيت تخليقي بالكامل', durationMin: 30, taxCode: 'standard', partIds: ['eng'], retired: false, version: 1, priceFils: 18500, generalPriceFils: 18500 },
    { id: uid('svc'), code: 'BRK-01', nameEn: 'Front Brake Pads Replacement', nameAr: 'تغيير فحمات الفرامل الأمامية', durationMin: 45, taxCode: 'standard', partIds: ['wfl', 'wfr'], retired: false, version: 1, priceFils: 24000, generalPriceFils: 24000 },
    { id: uid('svc'), code: 'AC-01', nameEn: 'AC Gas Refill & Check', nameAr: 'تعبئة وفحص غاز التكييف', durationMin: 40, taxCode: 'standard', partIds: ['hood', 'eng'], retired: false, version: 1, priceFils: 15000, generalPriceFils: 15000 },
    { id: uid('svc'), code: 'TIR-01', nameEn: 'Wheel Alignment & Balance', nameAr: 'ميزان وترصيص العجلات', durationMin: 35, taxCode: 'standard', partIds: ['wfl', 'wfr', 'wrl', 'wrr'], retired: false, version: 1, priceFils: 12000, generalPriceFils: 12000 },
    { id: uid('svc'), code: 'BAT-01', nameEn: 'Battery Replacement', nameAr: 'استبدال البطارية', durationMin: 20, taxCode: 'standard', partIds: ['hood'], retired: false, version: 1, priceFils: 32000, generalPriceFils: 32000 },
    { id: uid('svc'), code: 'DIAG-01', nameEn: 'Full Computer Diagnostics', nameAr: 'فحص كمبيوتر شامل', durationMin: 25, taxCode: 'standard', partIds: ['eng'], retired: false, version: 1, priceFils: 10000, generalPriceFils: 10000 },
  ];

  const c1Id = uid('cus'), c2Id = uid('cus'), c3Id = uid('cus');
  const v1 = { id: uid('veh'), plateKey: '12-34567', plateCode: '12', plateNumber: '34567', plateType: 'private', make: 'Toyota', model: 'Land Cruiser', year: 2023, color: 'Pearl White', mileage: 42800, version: 1, createdAt: '2025-04-10T09:00:00Z', customer: { id: c1Id, name: 'Faisal Al-Rashidi' }, owners: [] };
  const v2 = { id: uid('veh'), plateKey: '44-89102', plateCode: '44', plateNumber: '89102', plateType: 'private', make: 'Lexus', model: 'LX600', year: 2024, color: 'Black', mileage: 18500, version: 1, createdAt: '2025-06-22T11:30:00Z', customer: { id: c2Id, name: 'Mariam Al-Enezi' }, owners: [] };
  const v3 = { id: uid('veh'), plateKey: '7-55210', plateCode: '7', plateNumber: '55210', plateType: 'private', make: 'Nissan', model: 'Patrol', year: 2022, color: 'Silver', mileage: 68200, version: 1, createdAt: '2025-02-05T08:15:00Z', customer: { id: c3Id, name: 'Bader Al-Ajmi' }, owners: [] };

  const customers = [
    { id: c1Id, name: 'Faisal Al-Rashidi', phone: '99112233', preferredLocale: 'ar', whatsappOptIn: true, version: 1, createdAt: '2025-04-10T09:00:00Z', vehicles: [v1], stats: { visits: 4, totalSpendFils: 124500, lastVisitAt: nowIso(), favouriteService: 'Full Synthetic Oil Change' } },
    { id: c2Id, name: 'Mariam Al-Enezi', phone: '66445577', preferredLocale: 'en', whatsappOptIn: true, version: 1, createdAt: '2025-06-22T11:30:00Z', vehicles: [v2], stats: { visits: 2, totalSpendFils: 54000, lastVisitAt: nowIso(), favouriteService: 'AC Gas Refill & Check' } },
    { id: c3Id, name: 'Bader Al-Ajmi', phone: '55889900', preferredLocale: 'ar', whatsappOptIn: false, version: 1, createdAt: '2025-02-05T08:15:00Z', vehicles: [v3], stats: { visits: 6, totalSpendFils: 198000, lastVisitAt: nowIso(), favouriteService: 'Front Brake Pads Replacement' } },
  ];

  const ord1 = {
    id: uid('ord'), number: `${code.slice(0, 3)}-1042`, status: 'in_progress', problem: 'Brake squeaking + 40k oil service', mileage: 42800,
    subtotalFils: 42500, taxFils: 0, totalFils: 42500, openedAt: nowIso(), startedAt: nowIso(), elapsedSeconds: 1240, version: 1,
    branch: { id: b1.id, name: b1.name }, lead: { id: workers[1].id, name: workers[1].fullNameEn },
    vehicle: { id: v1.id, plateKey: v1.plateKey, plateCode: v1.plateCode, plateNumber: v1.plateNumber, make: v1.make, model: v1.model, year: v1.year, color: v1.color },
    customer: { id: c1Id, name: 'Faisal Al-Rashidi' },
    items: [
      { id: uid('itm'), serviceId: services[0].id, nameEn: services[0].nameEn, nameAr: services[0].nameAr, qty: 1, unitPriceFils: 18500, lineTotalFils: 18500, taxFils: 0, partIds: ['eng'], status: 'done', paused: false, assignee: { id: workers[1].id, name: workers[1].fullNameEn }, workedSeconds: 900, running: false, doneAt: nowIso(), version: 1, outcomes: [{ part: 'eng', outcome: 'repaired', note: '5W-30 synthetic' }] },
      { id: uid('itm'), serviceId: services[1].id, nameEn: services[1].nameEn, nameAr: services[1].nameAr, qty: 1, unitPriceFils: 24000, lineTotalFils: 24000, taxFils: 0, partIds: ['wfl', 'wfr'], status: 'working', paused: false, assignee: { id: workers[4].id, name: workers[4].fullNameEn }, workedSeconds: 340, running: true, startedAt: nowIso(), version: 1, outcomes: [] },
    ],
    progress: { done: 1, total: 2 }, canMarkReady: false, events: [], serverTime: nowIso(), permissions: { cancel: true },
  };

  const ord2 = {
    id: uid('ord'), number: `${code.slice(0, 3)}-1043`, status: 'ready', problem: 'AC warm air at idle', mileage: 18500,
    subtotalFils: 15000, taxFils: 0, totalFils: 15000, openedAt: nowIso(), startedAt: nowIso(), readyAt: nowIso(), elapsedSeconds: 2100, version: 1,
    branch: { id: b1.id, name: b1.name }, lead: { id: workers[1].id, name: workers[1].fullNameEn },
    vehicle: { id: v2.id, plateKey: v2.plateKey, plateCode: v2.plateCode, plateNumber: v2.plateNumber, make: v2.make, model: v2.model, year: v2.year, color: v2.color },
    customer: { id: c2Id, name: 'Mariam Al-Enezi' },
    items: [
      { id: uid('itm'), serviceId: services[2].id, nameEn: services[2].nameEn, nameAr: services[2].nameAr, qty: 1, unitPriceFils: 15000, lineTotalFils: 15000, taxFils: 0, partIds: ['hood', 'eng'], status: 'done', paused: false, assignee: { id: workers[5].id, name: workers[5].fullNameEn }, workedSeconds: 1800, running: false, doneAt: nowIso(), version: 1, outcomes: [{ part: 'eng', outcome: 'repaired' }] },
    ],
    progress: { done: 1, total: 1 }, canMarkReady: true, events: [], serverTime: nowIso(), permissions: { cancel: true },
  };

  const rec1 = {
    id: uid('rcp'), number: `RCP-${code.slice(0, 3)}-0881`, issuedAt: nowIso(), orderId: uid('ord'), orderNumber: `${code.slice(0, 3)}-1040`,
    plateKey: v3.plateKey, station: displayName, branch: b1.name, customer: 'Bader Al-Ajmi', cashier: 'Karim Adel',
    lines: [{ name: 'Battery Replacement', nameAr: 'استبدال البطارية', qty: 1, unitFils: 32000, lineFils: 32000, taxFils: 0 }],
    subtotalFils: 32000, taxFils: 0, totalFils: 32000, changeFils: 0,
    payments: [{ method: 'knet', amountFils: 32000, reference: 'KN-984312', at: nowIso() }],
    refunds: [], refundedFils: 0, refundableFils: 32000, whatsappQueued: false, pdfReady: true, whatsappStatus: 'sent', permissions: { refund: true },
  };

  return {
    code, displayName, displayNameAr,
    profile: { displayNameAr, phone: '+965 2244 1000', address: 'Shuwaikh Industrial Area, Kuwait', governorate: 'Al Asimah' },
    tax: { enabled: false, ratePct: 0, pricesIncludeTax: true },
    settings: { receiptLogo: true, askRating: true, notify: { orderReady: true, lateCheckIn: true, refunds: true, drawerReminder: true }, version: 1, whatsapp: { configured: true }, knet: { mode: 'manual_reference' }, push: { android: true, ios: true } },
    aiConsent: { plateTraining: true, textVersion: 'plate-training-v1', setAt: nowIso() },
    supportAccess: { active: null, history: [] },
    branches: [b1, b2], workers, services, customers, vehicles: [v1, v2, v3], orders: [ord1, ord2], receipts: [rec1],
    attachments: new Map(),
    notifications: [
      { id: uid('ntf'), kind: 'order_ready', titleEn: `Order ${ord2.number} is ready for checkout`, titleAr: `الطلب ${ord2.number} جاهز للدفع`, data: { orderId: ord2.id }, createdAt: nowIso(), readAt: null },
      { id: uid('ntf'), kind: 'late_checkin', titleEn: 'Tariq Ali checked in 12 min late', titleAr: 'سجّل طارق علي الحضور متأخراً ١٢ دقيقة', data: {}, createdAt: nowIso(), readAt: null },
    ],
    audit: [
      { seq: 103, actorKind: 'user', actorName: 'Karim Adel', action: 'order.created', targetType: 'order', targetId: ord1.id, at: nowIso() },
      { seq: 102, actorKind: 'user', actorName: 'Ahmed Al-Sabah', action: 'service.price_updated', targetType: 'service', targetId: services[0].id, at: nowIso() },
      { seq: 101, actorKind: 'user', actorName: 'Noura Al-Mutairi', action: 'cash_drawer.closed', targetType: 'branch', targetId: b1.id, at: nowIso() },
    ],
    roles: Object.entries(ROLE_PERMS).map(([name, perms], i) => ({ id: `role_${i + 1}`, name, isSystem: true, description: `${name} system role`, permissions: perms, users: workers.filter((w) => w.roles.includes(name)).length })),
    taxRates: [{ taxCode: 'standard', ratePct: 0.0, effectiveFrom: '2025-01-01' }, { taxCode: 'zero', ratePct: 0.0, effectiveFrom: '2025-01-01' }],
    drawers: new Map(),
    attendance: new Map([[workers[1].id, { id: uid('att'), userId: workers[1].id, branchId: b1.id, workDate: todayStr(), checkInAt: nowIso(), methodIn: 'face', lateMinutes: 0, status: 'open' }]]),
    orderSeq: 1044,
    receiptSeq: 882,
  };
}

const stations = new Map([
  ['ALNOUR', createStation('ALNOUR', 'Al-Nour Auto Care', 'النور لخدمة السيارات', 'Shuwaikh Main', 'Salmiya Express')],
  ['SPEEDFIX', createStation('SPEEDFIX', 'SpeedFix Garage', 'سبيد فيكس', 'Rai Center', 'Hawalli Bay')],
  ['DELTA1', createStation('DELTA1', 'Delta One Motors', 'دلتا ون موتورز', 'Fahaheel Workshop', 'Sabhan Service')],
]);

const devices = new Map(); // deviceId -> stationCode
const tokens = new Map();  // token -> { stationCode, userId, type: 'access'|'refresh'|'setup', mfaSecret? }

function problem(res, status, code, detail) {
  const body = JSON.stringify({ type: 'about:blank', title: code, status, code, detail: detail || code });
  res.writeHead(status, { 'Content-Type': 'application/problem+json', 'Access-Control-Allow-Origin': '*' });
  res.end(body);
}

function json(res, data, status = 200) {
  res.writeHead(status, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' });
  res.end(JSON.stringify(data));
}

function readBody(req) {
  return new Promise((resolve) => {
    const chunks = [];
    req.on('data', (c) => chunks.push(c));
    req.on('end', () => resolve(Buffer.concat(chunks)));
  });
}

function parseJson(buf) {
  try { return buf.length ? JSON.parse(buf.toString('utf8')) : {}; } catch { return {}; }
}

function toOrderSummary(o) {
  return {
    id: o.id, number: o.number, status: o.status, problem: o.problem, totalFils: o.totalFils,
    openedAt: o.openedAt, startedAt: o.startedAt, readyAt: o.readyAt, elapsedSeconds: o.elapsedSeconds,
    waitingSeconds: 0, version: o.version, branch: o.branch, vehicle: o.vehicle, customer: o.customer,
    lead: o.lead, services: o.items.map((i) => i.nameEn), assignees: [...new Set(o.items.map((i) => i.assignee?.name).filter(Boolean))],
    progress: o.progress,
  };
}

function recomputeOrder(o) {
  const active = o.items.filter((i) => i.status !== 'removed');
  const done = active.filter((i) => i.status === 'done' || i.status === 'skipped').length;
  o.progress = { done, total: active.length };
  o.subtotalFils = active.filter((i) => i.status !== 'skipped').reduce((s, i) => s + i.lineTotalFils, 0);
  o.totalFils = o.subtotalFils + o.taxFils;
  o.canMarkReady = active.length > 0 && done === active.length && (o.status === 'open' || o.status === 'in_progress');
  if (o.status === 'open' && active.some((i) => i.status === 'working' || i.status === 'done')) o.status = 'in_progress';
  return o;
}

function mePayload(st, user) {
  const perms = [...new Set(user.roles.flatMap((r) => ROLE_PERMS[r] || []))];
  return { id: user.id, username: user.username, displayName: user.fullNameEn, roles: user.roles, permissions: perms, stationName: st.displayName, locale: user.locale || 'en' };
}

function getAuth(req) {
  const h = req.headers.authorization || '';
  const tok = h.startsWith('Bearer ') ? h.slice(7).trim() : null;
  if (!tok || !tokens.has(tok)) return null;
  const info = tokens.get(tok);
  const st = stations.get(info.stationCode);
  const user = st?.workers.find((w) => w.id === info.userId);
  return st && user ? { st, user, info, tok } : null;
}

const server = http.createServer(async (req, res) => {
  const started = Date.now();
  const url = new URL(req.url, `http://localhost:${PORT}`);
  const method = req.method || 'GET';
  const rawPath = url.pathname.replace(/^\/v1/, '') || '/';
  const finishLog = () => console.log(`${method} ${url.pathname} -> ${res.statusCode} (${Date.now() - started}ms)`);
  res.on('finish', finishLog);

  if (method === 'OPTIONS') {
    res.writeHead(204, { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': '*', 'Access-Control-Allow-Headers': '*' });
    return res.end();
  }

  try {
    const rawBuf = await readBody(req);
    const body = (req.headers['content-type'] || '').includes('json') ? parseJson(rawBuf) : {};

    // Public endpoints
    if (method === 'GET' && rawPath === '/health') return json(res, { status: 'ok', db: 'up', time: nowIso() });
    if (method === 'GET' && rawPath === '/demo-files/receipt.pdf') {
      res.writeHead(200, { 'Content-Type': 'application/pdf' });
      return res.end(Buffer.from('%PDF-1.4\n% GarageOS Demo Receipt\n%%EOF\n'));
    }
    if (method === 'PUT' && rawPath.startsWith('/demo-upload/')) {
      res.writeHead(200); return res.end();
    }

    if (method === 'POST' && rawPath === '/devices/bind') {
      const code = String(body.stationCode || '').trim().toUpperCase();
      const st = stations.get(code);
      if (!st) return problem(res, 404, 'STATION_NOT_FOUND', 'Station code not found');
      const deviceId = uid('dev');
      devices.set(deviceId, code);
      return json(res, { deviceId, stationCode: st.code, stationName: st.displayName, defaultLocale: 'en' });
    }

    if (method === 'POST' && rawPath === '/auth/login') {
      const code = String(body.stationCode || '').trim().toUpperCase();
      const st = stations.get(code);
      if (!st) return problem(res, 404, 'STATION_NOT_FOUND');
      const user = st.workers.find((w) => w.username.toLowerCase() === String(body.username || '').trim().toLowerCase());
      if (!user || body.password !== DEMO_PASSWORD) return problem(res, 401, 'INVALID_CREDENTIALS');
      const me = mePayload(st, user);
      if (user._needsSetup) {
        const setupTok = uid('stp');
        tokens.set(setupTok, { stationCode: st.code, userId: user.id, type: 'setup' });
        return json(res, { accessToken: setupTok, expiresIn: 600, mustChangePassword: true, setup: { password: true, mfa: true }, user: me });
      }
      const accessToken = uid('acc'), refreshToken = uid('ref');
      tokens.set(accessToken, { stationCode: st.code, userId: user.id, type: 'access' });
      tokens.set(refreshToken, { stationCode: st.code, userId: user.id, type: 'refresh' });
      return json(res, { accessToken, refreshToken, expiresIn: 3600, user: me });
    }

    if (method === 'POST' && rawPath === '/auth/refresh') {
      const info = tokens.get(body.refreshToken);
      if (!info || info.type !== 'refresh') return problem(res, 401, 'TOKEN_STALE');
      const accessToken = uid('acc'), refreshToken = uid('ref');
      tokens.set(accessToken, { stationCode: info.stationCode, userId: info.userId, type: 'access' });
      tokens.set(refreshToken, { stationCode: info.stationCode, userId: info.userId, type: 'refresh' });
      return json(res, { accessToken, refreshToken, expiresIn: 3600 });
    }

    // Authenticated endpoints
    const auth = getAuth(req);
    if (!auth) return problem(res, 401, 'UNAUTHORIZED', 'Sign in required');
    const { st, user, tok } = auth;

    if (method === 'GET' && rawPath === '/auth/me') return json(res, mePayload(st, user));
    if (method === 'POST' && rawPath === '/auth/logout') { tokens.delete(tok); return json(res, {}); }
    if (method === 'POST' && rawPath === '/auth/password') {
      const nextTok = uid('stp');
      tokens.set(nextTok, { stationCode: st.code, userId: user.id, type: 'setup' });
      return json(res, { accessToken: nextTok, setup: { password: false, mfa: true } });
    }
    if (method === 'POST' && rawPath === '/auth/mfa/setup') {
      return json(res, { secret: 'JBSWY3DPEHPK3PXP', otpauthUri: `otpauth://totp/GarageOS:${user.username}?secret=JBSWY3DPEHPK3PXP&issuer=GarageOS` });
    }
    if (method === 'POST' && rawPath === '/auth/mfa/enable') {
      user._needsSetup = false;
      const accessToken = uid('acc'), refreshToken = uid('ref');
      tokens.set(accessToken, { stationCode: st.code, userId: user.id, type: 'access' });
      tokens.set(refreshToken, { stationCode: st.code, userId: user.id, type: 'refresh' });
      return json(res, { accessToken, refreshToken, expiresIn: 3600, recoveryCodes: ['ABCD-1234', 'EFGH-5678', 'IJKL-9012', 'MNOP-3456', 'QRST-7890', 'UVWX-1122'] });
    }

    // Station setup & usage
    if (method === 'GET' && rawPath === '/station/setup') {
      return json(res, { station: { code: st.code, displayName: st.displayName, currency: 'KWD', timeZone: 'Asia/Kuwait', defaultLocale: 'ar' }, profile: st.profile, tax: st.tax, steps: { details: true, tax: true, branch: true }, completedAt: nowIso(), version: 1 });
    }
    if (method === 'PUT' && rawPath === '/station/setup/profile') {
      Object.assign(st.profile, body);
      return json(res, { station: { code: st.code, displayName: st.displayName, currency: 'KWD', timeZone: 'Asia/Kuwait', defaultLocale: 'ar' }, profile: st.profile, tax: st.tax, steps: { details: true, tax: true, branch: true }, version: 2 });
    }
    if (method === 'PUT' && rawPath === '/station/setup/tax') {
      Object.assign(st.tax, body);
      return json(res, { station: { code: st.code, displayName: st.displayName }, profile: st.profile, tax: st.tax, steps: { details: true, tax: true, branch: true }, version: 2 });
    }
    if (method === 'POST' && rawPath === '/station/setup/complete') {
      return json(res, { station: { code: st.code, displayName: st.displayName }, profile: st.profile, tax: st.tax, steps: { details: true, tax: true, branch: true }, completedAt: nowIso(), version: 2 });
    }
    if (method === 'GET' && rawPath === '/station/usage') {
      return json(res, { workers: { used: st.workers.length, limit: 25 }, branches: { used: st.branches.length, limit: 5 } });
    }

    // Branches
    if (method === 'GET' && rawPath === '/branches') return json(res, { items: st.branches, usage: { used: st.branches.length, limit: 5 } });
    if (method === 'POST' && rawPath === '/branches') {
      const b = { id: uid('br'), name: body.name, address: body.address || '', phone: body.phone || '', isActive: true, version: 1, workers: 0, geofence: body.geofence || { lat: 29.35, lng: 47.95, radiusM: 100 }, warnings: [] };
      st.branches.push(b); return json(res, b, 201);
    }

    // Workers & my profile
    if (method === 'GET' && rawPath === '/me/profile') return json(res, user);
    if (method === 'PATCH' && rawPath === '/me/profile') { Object.assign(user, body); return json(res, user); }
    if (method === 'GET' && rawPath === '/workers') {
      const q = (url.searchParams.get('q') || '').toLowerCase();
      const items = st.workers.filter((w) => !q || w.fullNameEn.toLowerCase().includes(q) || w.username.toLowerCase().includes(q));
      return json(res, { items, seats: { used: st.workers.length, limit: 25 } });
    }
    if (method === 'GET' && rawPath === '/workers/suggest-username') {
      const slug = String(url.searchParams.get('name') || 'worker').toLowerCase().replace(/[^a-z0-9]+/g, '.');
      return json(res, { username: slug });
    }
    if (method === 'POST' && rawPath === '/workers') {
      const br = st.branches.find((b) => b.id === body.primaryBranchId) || st.branches[0];
      const w = { id: uid('usr'), username: body.username || body.fullNameEn.toLowerCase().replace(/[^a-z0-9]+/g, '.'), employeeCode: `EMP-0${st.workers.length + 1}`, fullNameEn: body.fullNameEn, fullNameAr: body.fullNameAr, jobTitle: body.jobTitle || 'Technician', status: 'active', roles: [body.role || 'worker'], primaryBranch: { id: br.id, name: br.name }, faceEnrolled: false, version: 1, mustChangePassword: true, locale: 'ar', phone: body.phone, employmentType: 'full_time', assignedHoursPerDay: 8, branches: [{ id: br.id, name: br.name, isPrimary: true }], schedule: [], hasWorkerProfile: true };
      st.workers.push(w);
      return json(res, { worker: w, temporaryPassword: DEMO_PASSWORD, seats: { used: st.workers.length, limit: 25 } }, 201);
    }
    let m;
    if ((m = rawPath.match(/^\/workers\/([^/]+)$/))) {
      const w = st.workers.find((x) => x.id === m[1]);
      if (!w) return problem(res, 404, 'NOT_FOUND');
      if (method === 'GET') return json(res, w);
      if (method === 'PATCH') { Object.assign(w, body); return json(res, w); }
    }
    if ((m = rawPath.match(/^\/workers\/([^/]+)\/reset-password$/)) && method === 'POST') return json(res, { temporaryPassword: DEMO_PASSWORD });
    if ((m = rawPath.match(/^\/workers\/([^/]+)\/deactivate$/)) && method === 'POST') {
      const w = st.workers.find((x) => x.id === m[1]);
      if (w) { w.status = 'deactivated'; w.deactivationReason = body.reason; }
      return json(res, w || {});
    }
    if ((m = rawPath.match(/^\/workers\/([^/]+)\/devices$/)) && method === 'GET') {
      return json(res, [{ deviceId: 'dev_demo_1', platform: 'ios', model: 'iPhone 16 Pro', appVersion: '0.1.0', signedIn: true, revoked: false, lastSeen: nowIso() }]);
    }
    if ((m = rawPath.match(/^\/workers\/([^/]+)\/face(\/enrollments(\/frames)?)?$/))) {
      const w = st.workers.find((x) => x.id === m[1]);
      if (method === 'POST' && w) w.faceEnrolled = true;
      if (method === 'DELETE' && w) w.faceEnrolled = false;
      return json(res, { enrolled: Boolean(w?.faceEnrolled), enrolledAt: nowIso(), engine: 'demo-face', modelVersion: '1.4.0-kw', quality: 0.96, frames: 3 });
    }

    // Services
    if (method === 'GET' && rawPath === '/services') return json(res, st.services);
    if (method === 'POST' && rawPath === '/services') {
      const s = { id: uid('svc'), code: `SVC-${st.services.length + 1}`, nameEn: body.nameEn, nameAr: body.nameAr, durationMin: body.durationMin || 30, taxCode: 'standard', partIds: body.partIds || [], retired: false, version: 1, priceFils: body.priceFils || 10000 };
      st.services.push(s); return json(res, s, 201);
    }

    // Customers & Vehicles & Plates
    if (method === 'GET' && rawPath === '/customers') {
      const q = (url.searchParams.get('q') || '').toLowerCase();
      const list = st.customers.filter((c) => !q || c.name.toLowerCase().includes(q) || (c.phone || '').includes(q) || c.vehicles.some((v) => v.plateKey.includes(q)))
        .map((c) => ({ id: c.id, name: c.name, phone: c.phone, preferredLocale: c.preferredLocale, whatsappOptIn: c.whatsappOptIn, vehicles: c.vehicles.length, version: c.version, createdAt: c.createdAt, plates: c.vehicles.map((v) => v.plateKey) }));
      return json(res, { mode: q ? 'search' : 'recent', items: list });
    }
    if ((m = rawPath.match(/^\/customers\/([^/]+)$/)) && method === 'GET') {
      const c = st.customers.find((x) => x.id === m[1]);
      return c ? json(res, c) : problem(res, 404, 'NOT_FOUND');
    }
    if ((m = rawPath.match(/^\/customers\/([^/]+)\/consent$/)) && method === 'POST') {
      const c = st.customers.find((x) => x.id === m[1]);
      if (!c) return problem(res, 404, 'NOT_FOUND');
      c.whatsappOptIn = Boolean(body.whatsappOptIn);
      return json(res, { id: c.id, name: c.name, phone: c.phone, preferredLocale: c.preferredLocale, whatsappOptIn: c.whatsappOptIn, vehicles: c.vehicles.length, version: c.version });
    }
    if (method === 'POST' && rawPath === '/vehicles') {
      const plate = String(body.plate || '12-00000').trim();
      const [plateCode, plateNumber] = plate.includes('-') ? plate.split('-') : ['12', plate];
      let cust = body.customerId ? st.customers.find((c) => c.id === body.customerId) : null;
      if (!cust && body.newCustomer) {
        cust = { id: uid('cus'), name: body.newCustomer.name, phone: body.newCustomer.phone, preferredLocale: 'ar', whatsappOptIn: Boolean(body.newCustomer.whatsappOptIn), version: 1, createdAt: nowIso(), vehicles: [], stats: { visits: 0, totalSpendFils: 0 } };
        st.customers.push(cust);
      }
      const v = { id: uid('veh'), plateKey: `${plateCode}-${plateNumber}`, plateCode, plateNumber, plateType: 'private', make: body.make, model: body.model, year: body.year, color: body.color, mileage: body.mileage, version: 1, createdAt: nowIso(), customer: cust ? { id: cust.id, name: cust.name } : null, owners: [] };
      st.vehicles.push(v);
      if (cust) cust.vehicles.push(v);
      return json(res, v, 201);
    }
    if ((m = rawPath.match(/^\/vehicles\/([^/]+)$/)) && method === 'GET') {
      const v = st.vehicles.find((x) => x.id === m[1]);
      return v ? json(res, v) : problem(res, 404, 'NOT_FOUND');
    }
    if ((m = rawPath.match(/^\/vehicles\/([^/]+)\/history$/)) && method === 'GET') {
      const visits = st.orders.filter((o) => o.vehicle.id === m[1]).map((o) => ({ orderId: o.id, number: o.number, status: o.status, openedAt: o.openedAt, totalFils: o.totalFils, mileage: o.mileage, services: o.items.map((i) => i.nameEn), workers: [], followUps: [] }));
      return json(res, { items: visits, hasPendingFollowUp: false });
    }
    if ((m = rawPath.match(/^\/vehicles\/([^/]+)\/parts-map$/)) && method === 'GET') {
      return json(res, {
        parts: [
          { part: 'eng', lastOutcome: 'repaired', lastAt: nowIso(), history: [{ at: nowIso(), outcome: 'repaired', service: 'Full Synthetic Oil Change', note: '5W-30 synthetic', worker: 'Karim Adel', orderNumber: `${st.code.slice(0, 3)}-1042` }] },
          { part: 'wfl', lastOutcome: 'replaced', lastAt: nowIso(), history: [{ at: nowIso(), outcome: 'replaced', service: 'Front Brake Pads', worker: 'Tariq Ali' }] },
          { part: 'wfr', lastOutcome: 'attention', lastAt: nowIso(), history: [{ at: nowIso(), outcome: 'attention', service: 'Brake rotor wear', note: 'Check next visit', worker: 'Tariq Ali' }] },
        ],
      });
    }
    if (method === 'POST' && rawPath === '/plates/recognize') {
      return json(res, { found: true, plateKey: st.vehicles[0].plateKey, confidence: 0.97, layout: 'kuwait_private', modelVersion: 'plate-demo-v1', ms: 42.5, quota: { used: 14, limit: 500 } });
    }
    if (method === 'POST' && rawPath === '/plates/scans') {
      const pk = String(body.finalText || '').trim();
      const v = st.vehicles.find((x) => x.plateKey === pk);
      const open = v ? st.orders.find((o) => o.vehicle.id === v.id && (o.status === 'open' || o.status === 'in_progress')) : null;
      return json(res, { scanId: uid('scn'), plateKey: pk, wasCorrected: false, vehicle: v || null, openOrder: open ? { id: open.id, number: open.number, status: open.status } : null, quota: { used: 15, limit: 500 } });
    }

    // Orders
    if (method === 'GET' && rawPath === '/orders') {
      const scope = url.searchParams.get('scope') || 'active';
      const filtered = st.orders.filter((o) => scope === 'active' ? ['open', 'in_progress', 'ready'].includes(o.status) : true);
      const counts = { open: 0, in_progress: 0, ready: 0, closed: 0 };
      st.orders.forEach((o) => { counts[o.status] = (counts[o.status] || 0) + 1; });
      return json(res, { items: filtered.map(toOrderSummary), counts, serverTime: nowIso() });
    }
    if (method === 'GET' && rawPath === '/orders/assignees') {
      return json(res, st.workers.map((w) => ({ id: w.id, name: w.fullNameEn, jobTitle: w.jobTitle, roles: w.roles, openJobs: 1, isMe: w.id === user.id })));
    }
    if (method === 'POST' && rawPath === '/orders') {
      const v = st.vehicles.find((x) => x.id === body.vehicleId);
      if (!v) return problem(res, 404, 'NOT_FOUND');
      const items = (body.items || []).map((inp) => {
        const svc = st.services.find((s) => s.id === inp.serviceId) || st.services[0];
        const qty = inp.qty || 1;
        const unit = svc.priceFils || 10000;
        const asg = st.workers.find((w) => w.id === (inp.assigneeId || body.assigneeId));
        return { id: uid('itm'), serviceId: svc.id, nameEn: svc.nameEn, nameAr: svc.nameAr, qty, unitPriceFils: unit, lineTotalFils: unit * qty, taxFils: 0, partIds: svc.partIds || [], status: 'pending', paused: false, assignee: asg ? { id: asg.id, name: asg.fullNameEn } : null, workedSeconds: 0, running: false, version: 1, outcomes: [] };
      });
      const o = recomputeOrder({
        id: uid('ord'), number: `${st.code.slice(0, 3)}-${st.orderSeq++}`, status: 'open', problem: body.problem || null, mileage: body.mileage || v.mileage,
        subtotalFils: 0, taxFils: 0, totalFils: 0, openedAt: nowIso(), elapsedSeconds: 0, version: 1,
        branch: { id: st.branches[0].id, name: st.branches[0].name },
        vehicle: { id: v.id, plateKey: v.plateKey, plateCode: v.plateCode, plateNumber: v.plateNumber, make: v.make, model: v.model, year: v.year, color: v.color },
        customer: v.customer, items, progress: { done: 0, total: items.length }, canMarkReady: false, events: [], serverTime: nowIso(), permissions: { cancel: true },
      });
      st.orders.unshift(o);
      return json(res, o, 201);
    }
    if ((m = rawPath.match(/^\/orders\/([^/]+)$/)) && method === 'GET') {
      const o = st.orders.find((x) => x.id === m[1]);
      return o ? json(res, o) : problem(res, 404, 'NOT_FOUND');
    }
    if ((m = rawPath.match(/^\/orders\/([^/]+)\/(start|ready|reopen|cancel)$/)) && method === 'POST') {
      const o = st.orders.find((x) => x.id === m[1]);
      if (!o) return problem(res, 404, 'NOT_FOUND');
      if (m[2] === 'start') { o.status = 'in_progress'; o.startedAt = nowIso(); }
      if (m[2] === 'ready') { o.status = 'ready'; o.readyAt = nowIso(); }
      if (m[2] === 'reopen') { o.status = 'in_progress'; }
      if (m[2] === 'cancel') { o.status = 'cancelled'; o.cancelReason = body.reason; }
      return json(res, recomputeOrder(o));
    }
    if ((m = rawPath.match(/^\/orders\/([^/]+)\/items\/([^/]+)\/(start|pause|done|skip)$/)) && method === 'POST') {
      const o = st.orders.find((x) => x.id === m[1]);
      const it = o?.items.find((x) => x.id === m[2]);
      if (!o || !it) return problem(res, 404, 'NOT_FOUND');
      if (m[3] === 'start') { it.status = 'working'; it.running = true; it.paused = false; it.startedAt = nowIso(); }
      if (m[3] === 'pause') { it.status = 'pending'; it.running = false; it.paused = true; it.workedSeconds += 120; }
      if (m[3] === 'done') { it.status = 'done'; it.running = false; it.doneAt = nowIso(); it.outcomes = body.outcomes || []; it.note = body.note || it.note; }
      if (m[3] === 'skip') { it.status = 'skipped'; it.running = false; it.note = body.reason; }
      return json(res, recomputeOrder(o));
    }

    // Checkout & Receipts
    if ((m = rawPath.match(/^\/orders\/([^/]+)\/checkout$/)) && method === 'POST') {
      const o = st.orders.find((x) => x.id === m[1]);
      if (!o) return problem(res, 404, 'NOT_FOUND');
      o.status = 'closed';
      const paidCash = (body.payments || []).reduce((s, p) => s + (p.tenderedFils || p.amountFils), 0);
      const rcp = {
        id: uid('rcp'), number: `RCP-${st.code.slice(0, 3)}-0${st.receiptSeq++}`, issuedAt: nowIso(), orderId: o.id, orderNumber: o.number,
        plateKey: o.vehicle.plateKey, station: st.displayName, branch: o.branch?.name || st.branches[0].name, customer: o.customer?.name || null, cashier: user.fullNameEn,
        lines: o.items.filter((i) => i.status !== 'skipped').map((i) => ({ name: i.nameEn, nameAr: i.nameAr, qty: i.qty, unitFils: i.unitPriceFils, lineFils: i.lineTotalFils, taxFils: i.taxFils })),
        subtotalFils: o.subtotalFils, taxFils: o.taxFils, totalFils: o.totalFils, changeFils: Math.max(0, paidCash - o.totalFils),
        payments: (body.payments || []).map((p) => ({ ...p, at: nowIso() })), refunds: [], refundedFils: 0, refundableFils: o.totalFils,
        whatsappQueued: Boolean(body.sendWhatsapp), pdfReady: true, whatsappStatus: body.sendWhatsapp ? 'sent' : 'none', permissions: { refund: true },
      };
      st.receipts.unshift(rcp);
      return json(res, rcp, 201);
    }
    if ((m = rawPath.match(/^\/orders\/([^/]+)\/receipt$/)) && method === 'GET') {
      const rcp = st.receipts.find((r) => r.orderId === m[1]) || st.receipts[0];
      return rcp ? json(res, rcp) : problem(res, 404, 'NOT_FOUND');
    }
    if ((m = rawPath.match(/^\/receipts\/([^/]+)$/)) && method === 'GET') {
      const rcp = st.receipts.find((r) => r.id === m[1]);
      return rcp ? json(res, rcp) : problem(res, 404, 'NOT_FOUND');
    }
    if ((m = rawPath.match(/^\/receipts\/([^/]+)\/pdf$/)) && method === 'GET') {
      return json(res, { url: `http://127.0.0.1:${PORT}/v1/demo-files/receipt.pdf`, locale: 'en', expiresInSeconds: 300 });
    }
    if ((m = rawPath.match(/^\/receipts\/([^/]+)\/whatsapp$/)) && method === 'POST') return json(res, { queued: true });

    // Attendance
    if (method === 'GET' && rawPath === '/attendance/me') {
      const open = st.attendance.get(user.id) || null;
      return json(res, { today: todayStr(), checkedIn: Boolean(open && open.status === 'open'), open, faceEnrolled: true, faceReenrolRequired: false, pingMinutes: 10, branches: st.branches.map((b) => ({ id: b.id, name: b.name })), recent: open ? [open] : [] });
    }
    if (method === 'POST' && rawPath === '/attendance/challenges') {
      return json(res, { challengeId: uid('chl'), nonce: uid('nc'), kind: body.kind || 'check_in', direction: 'left', expiresAt: new Date(Date.now() + 120000).toISOString() });
    }
    if (method === 'POST' && (rawPath === '/attendance/check-in' || rawPath === '/attendance/check-out')) {
      const isOut = rawPath.endsWith('check-out');
      const rec = { id: uid('att'), userId: user.id, branchId: st.branches[0].id, workDate: todayStr(), checkInAt: nowIso(), checkOutAt: isOut ? nowIso() : null, methodIn: 'face', methodOut: isOut ? 'face' : null, lateMinutes: 0, earlyMinutes: 0, minutesWorked: isOut ? 485 : null, status: isOut ? 'closed' : 'open' };
      st.attendance.set(user.id, rec);
      return json(res, { result: 'accepted', record: rec, checks: { integrity: 'ok', location: { inside: true, branchId: st.branches[0].id, branchName: st.branches[0].name, distanceM: 28 }, challenge: true, liveness: 'passed', faceMatched: true }, models: { face: 'arcface-demo', liveness: 'liveness-1.4', livenessReleaseReady: true }, ms: 185 });
    }
    if (method === 'POST' && rawPath === '/attendance/pings') return json(res, { stored: (body.pings || []).length, insideNow: true });
    if (method === 'GET' && rawPath === '/attendance/board') {
      const workers = st.workers.map((w, idx) => ({ userId: w.id, name: w.fullNameEn, employeeCode: w.employeeCode, state: idx < 3 ? 'in' : (idx === 3 ? 'in_late' : 'out'), shifts: [{ start: '09:00', end: '17:00' }], records: [], minutesWorked: idx < 3 ? 310 : 480 }));
      return json(res, { date: todayStr(), totals: { workers: workers.length, in: 3, late: 1, out: 2, absent: 0, notYet: 0, off: 0 }, workers });
    }

    // Dashboards & Money
    if (method === 'GET' && rawPath === '/dashboard/owner') {
      return json(res, {
        range: url.searchParams.get('range') || '7d', from: todayStr(), to: todayStr(),
        revenueFils: 842500, receipts: 29, averageTicketFils: 29050, refundsFils: 15000, previousRevenueFils: 745000, changePct: 13.1,
        trend: [
          { day: '2026-11-27', revenueFils: 92000, receipts: 4 }, { day: '2026-11-28', revenueFils: 118000, receipts: 5 },
          { day: '2026-11-29', revenueFils: 105000, receipts: 4 }, { day: '2026-11-30', revenueFils: 134500, receipts: 5 },
          { day: '2026-12-01', revenueFils: 121000, receipts: 4 }, { day: '2026-12-02', revenueFils: 146000, receipts: 5 },
          { day: '2026-12-03', revenueFils: 126000, receipts: 4 },
        ],
        topServices: st.services.slice(0, 4).map((s, i) => ({ serviceId: s.id, nameEn: s.nameEn, nameAr: s.nameAr, qty: 12 - i * 2, revenueFils: (s.priceFils || 10000) * (12 - i * 2) })),
        orders: { open: 1, working: 2, ready: 1 }, attendance: { present: 4, late: 1, team: st.workers.length }, averageOrderMinutes: 46,
      });
    }
    if (method === 'GET' && rawPath === '/dashboard/finance') {
      return json(res, {
        from: url.searchParams.get('from') || todayStr(), to: url.searchParams.get('to') || todayStr(),
        receipts: 84, grossFils: 2480000, taxFils: 0, netSalesFils: 2480000, refunds: 2, refundsFils: 32000, netAfterRefundsFils: 2448000,
        byMethod: { cashFils: 780000, knetFils: 1240000, cardFils: 460000, cashRefundsFils: 12000 },
        byBranch: st.branches.map((b, i) => ({ branchId: b.id, branch: b.name, revenueFils: i === 0 ? 1680000 : 800000, receipts: i === 0 ? 56 : 28, refundsFils: i === 0 ? 32000 : 0 })),
        byMonth: [{ period: '2026-09', revenueFils: 1920000, refundsFils: 18000 }, { period: '2026-10', revenueFils: 2150000, refundsFils: 24000 }, { period: '2026-11', revenueFils: 2448000, refundsFils: 32000 }],
        drawer: { closes: 28, differenceFils: 0, shortFils: 0, overFils: 0 },
      });
    }
    if (method === 'GET' && rawPath === '/reports/performance') {
      return json(res, {
        from: url.searchParams.get('from') || todayStr(), to: url.searchParams.get('to') || todayStr(),
        workers: st.workers.map((w, i) => ({ userId: w.id, name: w.fullNameEn, servicesDone: 28 - i * 3, ordersTouched: 18 - i * 2, serviceRevenueFils: 540000 - i * 65000, workedServiceMinutes: 960, averageServiceMinutes: 34, daysPresent: 22, lateDays: i % 2, lateMinutes: (i % 2) * 8, minutesOnSite: 10560 })),
      });
    }
    if (method === 'GET' && rawPath === '/money/movements') {
      const items = st.receipts.flatMap((r) => r.payments.map((p, idx) => ({ id: `${r.id}_${idx}`, kind: 'payment', method: p.method, amountFils: p.amountFils, at: p.at || r.issuedAt, receiptId: r.id, receipt: r.number, by: r.cashier, branch: r.branch, plateKey: r.plateKey })));
      return json(res, { items });
    }
    if (method === 'GET' && rawPath === '/cash-drawer') {
      const bid = url.searchParams.get('branchId') || st.branches[0].id;
      const existing = st.drawers.get(bid);
      return json(res, existing || { status: 'open', branchId: bid, date: todayStr(), openingFloatFils: 50000, cashSalesFils: 145000, cashRefundsFils: 0, expectedFils: 195000, knetFils: 312000, cardFils: 88000, receipts: 14, noteAboveFils: 1000 });
    }
    if (method === 'POST' && rawPath === '/cash-drawer/close') {
      const bid = body.branchId || st.branches[0].id;
      const closed = { status: 'closed', branchId: bid, date: todayStr(), openingFloatFils: 50000, cashSalesFils: 145000, cashRefundsFils: 0, expectedFils: 195000, knetFils: 312000, cardFils: 88000, receipts: 14, countedFils: body.countedFils, differenceFils: (body.countedFils || 0) - 195000, leftFils: body.leftFils || 50000, note: body.note || null, closedBy: user.fullNameEn, closedAt: nowIso(), noteAboveFils: 1000 };
      st.drawers.set(bid, closed);
      return json(res, closed);
    }

    // System, Notifications, Settings, Plan, Support, Audit, Roles, Tax, Exports
    if (method === 'GET' && rawPath === '/notifications') return json(res, { unread: st.notifications.filter((n) => !n.readAt).length, items: st.notifications });
    if (method === 'GET' && rawPath === '/notifications/unread-count') return json(res, { unread: st.notifications.filter((n) => !n.readAt).length });
    if (method === 'POST' && rawPath === '/notifications/read') { st.notifications.forEach((n) => { n.readAt = nowIso(); }); return json(res, { marked: st.notifications.length }); }
    if (method === 'PUT' && rawPath === '/me/push-token') return json(res, {});
    if (method === 'GET' && rawPath === '/station/settings') return json(res, st.settings);
    if (method === 'PATCH' && rawPath === '/station/settings') { Object.assign(st.settings, body); return json(res, st.settings); }
    if (method === 'GET' && rawPath === '/station/plan') return json(res, { plan: { code: 'pro', name: 'GarageOS Pro', priceMonthly: 49, currency: 'KWD' }, status: 'active', customRoles: true, usage: { workers: { used: st.workers.length, limit: 25 }, branches: { used: st.branches.length, limit: 5 }, plateScansThisMonth: { used: 312, limit: 2000 } } });
    if (method === 'GET' && rawPath === '/station/ai-consent') return json(res, st.aiConsent);
    if (method === 'PUT' && rawPath === '/station/ai-consent') { st.aiConsent.plateTraining = Boolean(body.plateTraining); st.aiConsent.setAt = nowIso(); return json(res, st.aiConsent); }
    if (method === 'GET' && rawPath === '/station/support-access') return json(res, st.supportAccess);
    if (method === 'POST' && rawPath === '/station/support-access') {
      const g = { id: uid('sup'), grantedAt: nowIso(), expiresAt: new Date(Date.now() + (body.minutes || 60) * 60000).toISOString(), readOnly: body.readOnly !== false, includeMoney: Boolean(body.includeMoney), grantedBy: user.fullNameEn };
      st.supportAccess.active = g; st.supportAccess.history.unshift(g);
      return json(res, st.supportAccess);
    }
    if (method === 'DELETE' && rawPath === '/station/support-access') {
      if (st.supportAccess.active) st.supportAccess.active.revokedAt = nowIso();
      st.supportAccess.active = null;
      return json(res, st.supportAccess);
    }
    if (method === 'GET' && rawPath === '/audit') return json(res, { items: st.audit });
    if (method === 'GET' && rawPath === '/roles') return json(res, st.roles);
    if (method === 'GET' && rawPath === '/permissions') return json(res, PERMISSIONS.map(([code, description]) => ({ code, description })));
    if (method === 'GET' && rawPath === '/tax-rates') return json(res, st.taxRates);
    if (method === 'GET' && rawPath.startsWith('/exports/')) {
      res.writeHead(200, { 'Content-Type': rawPath.endsWith('.pdf') ? 'application/pdf' : 'text/csv' });
      return res.end(rawPath.endsWith('.pdf') ? '%PDF-1.4\n% Demo Finance Summary\n%%EOF\n' : 'id,number,status,totalKwd\n1,ALN-1042,in_progress,42.500\n');
    }

    return problem(res, 404, 'NOT_FOUND', `Unknown route: ${method} ${rawPath}`);
  } catch (err) {
    console.error(err);
    return problem(res, 500, 'INTERNAL_ERROR', err.message);
  }
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`GarageOS Demo Backend running at http://127.0.0.1:${PORT}/v1`);
  console.log(`Stations: ALNOUR, SPEEDFIX, DELTA1 | Users: owner, karim.adel, accountant, new.worker | Password: ${DEMO_PASSWORD}`);
});
