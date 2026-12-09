// Dùng chung cho mọi trang (khung app): thanh điều hướng, gọi API, khung thông báo.
// Trang của từng mục tự tạo file riêng (3.1 course-form, 3.2 course-list, 3.3 analytics) để không xung đột khi gộp nhánh.

const PAGES = [
  { href: '/', label: 'Trang chủ' },
  { href: '/course-form.html', label: '3.1 Quản lý khóa học' },
  { href: '/course-list.html', label: '3.2 Danh sách khóa học' },
  { href: '/analytics.html', label: '3.3 Thống kê & hồ sơ học viên' },
];

// Chèn thanh điều hướng vào <header id="nav"></header> của trang, đánh dấu trang hiện tại.
function renderNav() {
  const header = document.getElementById('nav');
  if (!header) return;
  const here = location.pathname === '/index.html' ? '/' : location.pathname;
  header.className = 'topbar';
  header.innerHTML = '<span class="brand">LMS · BTL2</span>';
  for (const page of PAGES) {
    const a = document.createElement('a');
    a.href = page.href;
    a.textContent = page.label;
    if (page.href === here) a.setAttribute('aria-current', 'page');
    header.append(a);
  }
}

// Gọi API, trả JSON. Lỗi HTTP ném Error có thêm .code (mã THROW của thủ tục/trigger) và .status.
async function api(path, { method = 'GET', body } = {}) {
  const res = await fetch(path, {
    method,
    headers: body === undefined ? {} : { 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const err = new Error(data.error || `Lỗi HTTP ${res.status}`);
    err.code = data.code;
    err.status = res.status;
    throw err;
  }
  return data;
}

// Thông báo từ CSDL có thể gộp nhiều lỗi nối bằng " | " (STRING_AGG trong trigger): tách thành danh sách.
function renderMessage(container, message) {
  container.replaceChildren();
  const parts = String(message).split(' | ');
  const first = document.createElement('p');
  first.textContent = parts[0];
  container.append(first);
  if (parts.length > 1) {
    const ul = document.createElement('ul');
    for (const part of parts.slice(1)) {
      const li = document.createElement('li');
      li.textContent = part;
      ul.append(li);
    }
    container.append(ul);
  }
}

// Khung thông báo đầu trang: kind = 'ok' | 'err'.
function showBanner(message, kind = 'ok', code) {
  const banner = document.getElementById('banner');
  if (!banner) return;
  renderMessage(banner, message);
  if (code) {
    const small = document.createElement('small');
    small.textContent = `Mã lỗi ${code}`;
    banner.append(small);
  }
  banner.className = `banner ${kind}`;
  banner.hidden = false;
  banner.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
}

function hideBanner() {
  const banner = document.getElementById('banner');
  if (banner) banner.hidden = true;
}

document.addEventListener('DOMContentLoaded', renderNav);
