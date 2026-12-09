// Mục 3.2: danh sách khóa học gọi GET /api/courses -> thủ tục 2.3a sp_Search_Courses.
// Lọc chạy trong thủ tục (WHERE), sắp xếp chạy ở trình duyệt. Sửa mở màn 3.1, xuất bản và xóa gọi thủ tục 2.1.

const $ = (id) => document.getElementById(id);
const filterForm = $('filter-form');
const tbody = document.querySelector('#courses tbody');
let rows = [];
let sort = { key: 'Creation_Date', dir: -1 };   // giống ORDER BY mặc định của thủ tục
let pendingDelete = null;

const NUMERIC = new Set(['Passing_Score', 'Enrolled_Count']);

function fillSelect(select, placeholder, items) {
  select.replaceChildren(new Option(placeholder, ''), ...items.map(([value, label]) => new Option(label, value)));
}

async function loadLookups() {
  const data = await api('/api/lookups');
  fillSelect($('orgId'), 'Tất cả', data.organizations.map((o) => [o.Organization_ID, `${o.Organization_ID} · ${o.Organization_Name}`]));
  fillSelect($('lecturerId'), 'Tất cả', data.lecturers.map((l) => [l.Lecturer_ID, `${l.Lecturer_ID} · ${l.Full_Name}`]));
}

function validateFilters() {
  const box = filterForm.querySelector('[data-field="keyword"]');
  const keyword = $('keyword').value.trim();
  const message = keyword.length > 100 ? 'Từ khóa tối đa 100 ký tự.'
    : /[%_[\]]/.test(keyword) ? 'Từ khóa không được chứa ký tự đại diện %, _, [ hoặc ].' : '';
  box.classList.toggle('invalid', message !== '');
  box.querySelector('.field-error').textContent = message;
  return message === '';
}

async function search() {
  if (!validateFilters()) return;
  const params = new URLSearchParams();
  for (const name of ['keyword', 'orgId', 'status', 'lecturerId']) {
    const value = $(name).value.trim();
    if (value) params.set(name, value);
  }
  $('summary').textContent = 'Đang tải…';
  try {
    rows = await api(`/api/courses?${params}`);
    render();
  } catch (e) {
    rows = [];
    render();
    showBanner(e.message, 'err', e.code);
  }
}

function compare(a, b) {
  const x = a[sort.key];
  const y = b[sort.key];
  const diff = NUMERIC.has(sort.key) ? Number(x) - Number(y) : String(x ?? '').localeCompare(String(y ?? ''), 'vi');
  return diff * sort.dir || a.Course_ID.localeCompare(b.Course_ID);
}

function cell(text, className) {
  const td = document.createElement('td');
  td.textContent = text;
  if (className) td.className = className;
  return td;
}

function actionButton(label, className, onClick) {
  const b = document.createElement('button');
  b.type = 'button';
  b.textContent = label;
  if (className) b.className = className;
  b.addEventListener('click', onClick);
  return b;
}

function render() {
  for (const th of document.querySelectorAll('#courses th[data-key]')) {
    th.dataset.sort = th.dataset.key === sort.key ? (sort.dir > 0 ? 'asc' : 'desc') : '';
  }
  const sorted = [...rows].sort(compare);
  tbody.replaceChildren(...sorted.map((c) => {
    const tr = document.createElement('tr');
    tr.dataset.id = c.Course_ID;
    const badge = document.createElement('span');
    badge.className = `badge ${c.Publication_Status}`;
    badge.textContent = c.Publication_Status;
    const status = cell('');
    status.append(badge);

    const actions = document.createElement('td');
    actions.className = 'row-actions';
    actions.append(actionButton('Sửa', '', () => { location.href = `/course-form.html?id=${encodeURIComponent(c.Course_ID)}`; }));
    if (c.Publication_Status === 'Draft') actions.append(actionButton('Xuất bản', 'primary', () => publish(c)));
    actions.append(actionButton('Xóa', 'danger', () => askDelete(c)));

    tr.append(
      cell(c.Course_ID, 'mono'), cell(c.Course_Name), cell(c.Organization_Name), cell(c.Lecturer_Name),
      status, cell(String(c.Creation_Date).slice(0, 10), 'nowrap'), cell(Number(c.Passing_Score).toFixed(2), 'num'),
      cell(c.Enrolled_Count, 'num'), actions,
    );
    return tr;
  }));
  $('empty').hidden = rows.length > 0;
  $('summary').textContent = `${rows.length} khóa học`;
}

function markRow(id) {
  for (const tr of tbody.rows) tr.classList.toggle('row-error', tr.dataset.id === id);
}

// Xuất bản từ danh sách: gửi lại đủ các cột hiện có, chỉ đổi trạng thái. Trigger kiểm tra điều kiện xuất bản.
async function publish(c) {
  hideBanner();
  try {
    await api(`/api/courses/${encodeURIComponent(c.Course_ID)}`, {
      method: 'PUT',
      body: {
        Course_Name: c.Course_Name, Description: c.Description, Publication_Status: 'Published',
        Passing_Score: c.Passing_Score, Organization_ID: c.Organization_ID, Lecturer_ID: c.Lecturer_ID,
      },
    });
    await search();
    showBanner(`Đã xuất bản khóa học ${c.Course_ID}.`, 'ok');
  } catch (e) {
    markRow(c.Course_ID);
    showBanner(e.message, 'err', e.code);
  }
}

function askDelete(c) {
  pendingDelete = c;
  $('confirm-text').textContent = `Xóa khóa học ${c.Course_ID} – ${c.Course_Name}?`;
  $('confirm-delete').returnValue = '';
  $('confirm-delete').showModal();
}

$('confirm-delete').addEventListener('close', async () => {
  const c = pendingDelete;
  pendingDelete = null;
  if ($('confirm-delete').returnValue !== 'ok' || !c) return;
  hideBanner();
  try {
    await api(`/api/courses/${encodeURIComponent(c.Course_ID)}`, { method: 'DELETE' });
    await search();
    showBanner(`Đã xóa khóa học ${c.Course_ID}.`, 'ok');
  } catch (e) {
    markRow(c.Course_ID);
    showBanner(e.message, 'err', e.code);
  }
});

for (const th of document.querySelectorAll('#courses th[data-key]')) {
  th.addEventListener('click', () => {
    sort = sort.key === th.dataset.key ? { key: sort.key, dir: -sort.dir } : { key: th.dataset.key, dir: 1 };
    render();
  });
}

filterForm.addEventListener('submit', (e) => {
  e.preventDefault();
  hideBanner();
  search();
});

$('reset').addEventListener('click', () => {
  filterForm.reset();
  validateFilters();
  hideBanner();
  search();
});

loadLookups()
  .then(search)
  .catch((e) => showBanner(`Không tải được dữ liệu: ${e.message}`, 'err'));
