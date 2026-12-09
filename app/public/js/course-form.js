// Mục 3.1: form thêm / sửa / xóa khóa học, gọi API courses_crud.js -> thủ tục 2.1.
// Mở thẳng một khóa học để sửa: /course-form.html?id=CRS006 (trang 3.2 dùng liên kết này).

// Mã lỗi THROW của thủ tục/trigger -> ô nhập liên quan, để hiện lỗi ngay cạnh ô đó.
const FIELD_BY_CODE = {
  51001: 'Course_ID', 51002: 'Course_ID', 51003: 'Course_ID', 51004: 'Course_ID',
  54001: 'Course_Name', 54002: 'Course_Name', 54003: 'Description', 54004: 'Passing_Score',
  54005: 'Organization_ID', 54006: 'Lecturer_ID',
  52001: 'Publication_Status', 55003: 'Publication_Status', 55004: 'Publication_Status',
  55005: 'Lecturer_ID',
};

const $ = (id) => document.getElementById(id);
const form = $('course-form');
const picker = $('picker');
let currentId = null;   // null: đang tạo mới
let violations = [];    // kết quả Checklist của khóa đang sửa

function setFieldError(name, message) {
  const box = form.querySelector(`[data-field="${name}"]`);
  box.classList.add('invalid');
  box.querySelector('.field-error').textContent = message;
}

function clearErrors() {
  for (const box of form.querySelectorAll('.field')) {
    box.classList.remove('invalid');
    box.querySelector('.field-error').textContent = '';
  }
  hideBanner();
}

function fillSelect(select, placeholder, items) {
  select.replaceChildren(new Option(placeholder, ''), ...items.map(([value, label]) => new Option(label, value)));
}

async function loadLookups(selectedId = '') {
  const data = await api('/api/lookups');
  fillSelect($('Organization_ID'), '— Chọn tổ chức —', data.organizations.map((o) => [
    o.Organization_ID,
    `${o.Organization_ID} · ${o.Organization_Name}${o.Coordinator_ID ? '' : ' (chưa có điều phối viên)'}`,
  ]));
  fillSelect($('Lecturer_ID'), '— Chọn giảng viên —', data.lecturers.map((l) => [
    l.Lecturer_ID, `${l.Lecturer_ID} · ${l.Full_Name}`,
  ]));
  fillSelect(picker, '+ Tạo khóa học mới', data.courses.map((c) => [
    c.Course_ID, `${c.Course_ID} · ${c.Course_Name} (${c.Publication_Status})`,
  ]));
  picker.value = selectedId;
}

function setCreateMode() {
  currentId = null;
  violations = [];
  form.reset();
  $('form-title').textContent = 'Tạo khóa học mới';
  $('Course_ID').readOnly = false;
  $('Creation_Date').readOnly = false;
  $('Publication_Status').value = 'Draft';
  $('Publication_Status').disabled = true;   // sp_Insert_Course luôn tạo Draft
  $('status-hint').textContent = 'Khóa học mới luôn là Draft. Xuất bản sau khi soạn đủ nội dung.';
  $('status-hint').className = 'hint';
  $('delete').hidden = true;
  picker.value = '';
  renderChecklist();
  history.replaceState(null, '', location.pathname);
}

async function loadCourse(id) {
  const c = await api(`/api/courses/${encodeURIComponent(id)}`);
  currentId = c.Course_ID;
  for (const name of ['Course_ID', 'Creation_Date', 'Course_Name', 'Description', 'Publication_Status',
    'Organization_ID', 'Lecturer_ID']) {
    $(name).value = c[name] ?? '';
  }
  $('Passing_Score').value = Number(c.Passing_Score);
  $('form-title').textContent = `Sửa khóa học ${c.Course_ID}`;
  $('Course_ID').readOnly = true;      // khóa chính: trigger chặn đổi (55002)
  $('Creation_Date').readOnly = true;  // sp_Update_Course không sửa ngày tạo
  $('Publication_Status').disabled = false;
  $('delete').hidden = false;
  picker.value = c.Course_ID;
  history.replaceState(null, '', `?id=${encodeURIComponent(c.Course_ID)}`);
  await refreshChecklist();
}

async function refreshChecklist() {
  violations = currentId
    ? await api(`/api/courses/${encodeURIComponent(currentId)}/publish-violations`)
    : [];
  renderChecklist();
}

function renderChecklist() {
  const list = $('checklist');
  const hint = $('checklist-hint');
  list.replaceChildren();
  if (!currentId) {
    hint.textContent = 'Lưu hoặc chọn một khóa học để xem các điều kiện xuất bản còn thiếu.';
  } else if (violations.length === 0) {
    hint.textContent = `Khóa học ${currentId} có thể xuất bản.`;
    const li = document.createElement('li');
    li.className = 'pass';
    li.textContent = '✓ Đạt đủ mọi điều kiện xuất bản';
    list.append(li);
  } else {
    hint.textContent = `Khóa học ${currentId} còn ${violations.length} điều kiện chưa đạt:`;
    for (const v of violations) {
      const li = document.createElement('li');
      li.textContent = v.Violation_Message;
      list.append(li);
    }
  }
  updateStatusHint();
}

// Báo trước khi người dùng chọn Published mà Checklist còn lỗi (trigger sẽ từ chối khi lưu).
function updateStatusHint() {
  if (!currentId) return;
  const hint = $('status-hint');
  if ($('Publication_Status').value === 'Published' && violations.length > 0) {
    hint.textContent = `Còn ${violations.length} điều kiện xuất bản chưa đạt (xem Checklist), lưu sẽ bị từ chối.`;
    hint.className = 'hint checklist-warn';
  } else {
    hint.textContent = 'Xuất bản cần đạt đủ Checklist. Chỉ chuyển về Draft được khi chưa có học viên ghi danh.';
    hint.className = 'hint';
  }
}

function readForm() {
  const value = (name) => $(name).value;
  return {
    Course_ID: value('Course_ID'),
    Creation_Date: value('Creation_Date'),
    Course_Name: value('Course_Name'),
    Description: value('Description'),
    Passing_Score: value('Passing_Score'),
    Publication_Status: value('Publication_Status'),
    Organization_ID: value('Organization_ID'),
    Lecturer_ID: value('Lecturer_ID'),
  };
}

// Cùng luật với thủ tục 2.1, để báo lỗi ngay không cần gửi lên máy chủ.
function validate(d) {
  const errors = {};
  if (!currentId) {
    if (!d.Course_ID.trim()) errors.Course_ID = 'Mã khóa học không được để trống.';
    else if (/[^A-Za-z0-9_-]/.test(d.Course_ID)) {
      errors.Course_ID = `Mã khóa học '${d.Course_ID}' chỉ được gồm chữ cái không dấu, chữ số, dấu gạch dưới hoặc gạch ngang, không có dấu cách.`;
    } else if (d.Course_ID.length > 20) errors.Course_ID = `Mã khóa học dài ${d.Course_ID.length} ký tự, tối đa 20 ký tự.`;
  }
  const name = d.Course_Name.trim();
  if (!name) errors.Course_Name = 'Tên khóa học không được để trống.';
  else if (name.length > 200) errors.Course_Name = `Tên khóa học dài ${name.length} ký tự, tối đa 200 ký tự.`;
  if (!d.Description.trim()) errors.Description = 'Mô tả khóa học không được để trống.';
  if (d.Passing_Score === '') {
    errors.Passing_Score = 'Điểm đạt không được để trống.';
  } else {
    const score = Number(d.Passing_Score);
    if (!(score >= 0 && score <= 1)) errors.Passing_Score = `Điểm đạt ${d.Passing_Score} không hợp lệ, phải nằm trong đoạn [0, 1].`;
  }
  if (!d.Organization_ID) errors.Organization_ID = 'Hãy chọn tổ chức cung cấp.';
  if (!d.Lecturer_ID) errors.Lecturer_ID = 'Hãy chọn giảng viên phụ trách.';
  return errors;
}

function showServerError(err) {
  const field = FIELD_BY_CODE[err.code];
  if (field) {
    const many = err.message.includes(' | ');
    setFieldError(field, many ? 'Chưa đạt, xem danh sách lỗi phía trên.' : err.message);
  }
  showBanner(err.message, 'err', err.code);
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  clearErrors();
  const d = readForm();

  if (!$('skip-client').checked) {
    const errors = validate(d);
    const names = Object.keys(errors);
    if (names.length > 0) {
      for (const name of names) setFieldError(name, errors[name]);
      showBanner('Dữ liệu chưa hợp lệ, hãy sửa các ô được đánh dấu đỏ.', 'err');
      $(names[0]).focus();
      return;
    }
  }

  $('save').disabled = true;
  try {
    if (!currentId) {
      const created = await api('/api/courses', {
        method: 'POST',
        body: {
          Course_ID: d.Course_ID, Course_Name: d.Course_Name, Description: d.Description,
          Passing_Score: d.Passing_Score, Organization_ID: d.Organization_ID, Lecturer_ID: d.Lecturer_ID,
          Creation_Date: d.Creation_Date,
        },
      });
      await loadLookups(created.Course_ID);
      await loadCourse(created.Course_ID);
      showBanner(`Đã tạo khóa học ${created.Course_ID} ở trạng thái Draft.`, 'ok');
    } else {
      const saved = await api(`/api/courses/${encodeURIComponent(currentId)}`, {
        method: 'PUT',
        body: {
          Course_Name: d.Course_Name, Description: d.Description, Publication_Status: d.Publication_Status,
          Passing_Score: d.Passing_Score, Organization_ID: d.Organization_ID, Lecturer_ID: d.Lecturer_ID,
        },
      });
      await loadLookups(saved.Course_ID);
      await loadCourse(saved.Course_ID);
      showBanner(`Đã lưu khóa học ${saved.Course_ID} (${saved.Publication_Status}).`, 'ok');
    }
  } catch (err) {
    showServerError(err);
    if (currentId) await refreshChecklist().catch(() => {});
  } finally {
    $('save').disabled = false;
  }
});

$('delete').addEventListener('click', () => {
  $('confirm-text').textContent = `Xóa khóa học ${currentId} – ${$('Course_Name').value}?`;
  // Bấm Esc đóng hộp thoại mà không đổi returnValue: xóa giá trị cũ để lần "OK" trước không bị dùng lại
  $('confirm-delete').returnValue = '';
  $('confirm-delete').showModal();
});

$('confirm-delete').addEventListener('close', async () => {
  if ($('confirm-delete').returnValue !== 'ok') return;
  const id = currentId;
  clearErrors();
  try {
    await api(`/api/courses/${encodeURIComponent(id)}`, { method: 'DELETE' });
    setCreateMode();
    await loadLookups();
    showBanner(`Đã xóa khóa học ${id} cùng toàn bộ nội dung soạn thảo.`, 'ok');
  } catch (err) {
    showBanner(err.message, 'err', err.code);
  }
});

$('new').addEventListener('click', () => {
  clearErrors();
  setCreateMode();
});

picker.addEventListener('change', async () => {
  clearErrors();
  if (!picker.value) return setCreateMode();
  try {
    await loadCourse(picker.value);
  } catch (err) {
    showBanner(err.message, 'err', err.code);
  }
});

$('Publication_Status').addEventListener('change', updateStatusHint);

(async function init() {
  try {
    await loadLookups();
    const id = new URLSearchParams(location.search).get('id');
    if (id) await loadCourse(id);
    else setCreateMode();
  } catch (err) {
    setCreateMode();
    showBanner(err.message, 'err', err.code);
  }
})();
