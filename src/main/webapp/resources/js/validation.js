/* 클라이언트 유효성 검사. 편의용이며 개발자도구로 우회할 수 있으므로,
 * 같은 규칙을 서버(Validator.java)가 다시 검사한다. 문구는 각 페이지가 출력하는 MSG 객체에서 읽는다(언어 설정을 따른다). */

function fail(msg, el) {
  alert(msg);
  if (el && el.focus) el.focus();
  return false;
}

function trimmed(el) { return el ? el.value.trim() : ""; }

/* 정규식: 서버와 동일 */
const RE = {
  id: /^[a-z][a-z0-9]{3,11}$/,
  password: /^(?=.*[A-Za-z])(?=.*\d).{8,20}$/,
  name: /^[가-힣a-zA-Z ]{2,30}$/,
  email: /^[\w.+-]+@[\w-]+(\.[\w-]+)+$/,
  invite: /^[A-Z0-9]{6}$/,
  digits: /^\d+$/
};

function validateLogin(f) {
  if (!trimmed(f.id) || !f.password.value) return fail(MSG.idPw, f.id);
  return true;
}

function validateJoin(f) {
  if (!RE.id.test(f.id.value)) return fail(MSG.id, f.id);
  if (!RE.password.test(f.password.value)) return fail(MSG.password, f.password);
  if (f.password.value !== f.passwordConfirm.value) return fail(MSG.passwordConfirm, f.passwordConfirm);
  if (!RE.name.test(f.name.value)) return fail(MSG.name, f.name);
  if (!RE.email.test(f.email.value)) return fail(MSG.email, f.email);
  return true;
}

function validateInvite(f) {
  f.inviteCode.value = f.inviteCode.value.trim().toUpperCase();
  if (!RE.invite.test(f.inviteCode.value)) return fail(MSG.inviteCode, f.inviteCode);
  return true;
}

/* 시장 개설 */
function validateMarket(f) {
  const typeEl = f.querySelector('input[name="type"]:checked') || f.querySelector('input[name="type"]');
  const type = typeEl ? typeEl.value : "";
  if (!["YESNO", "CHOICE", "RANGE"].includes(type)) return fail(MSG.type, null);

  const q = trimmed(f.question);
  if (q.length < 10 || q.length > 100) return fail(MSG.question, f.question);

  if (f.querySelector('[name="option"]') && type === "CHOICE") {
    const vals = Array.from(f.querySelectorAll('input[name="option"]')).map(i => i.value.trim()).filter(v => v);
    const low = vals.map(v => v.toLowerCase());
    const bad = vals.length < 2 || vals.length > 5 ||
      vals.some(v => v.length > 50) ||
      new Set(low).size !== low.length ||
      low.some(v => v === "기타" || v === "other" || v === "etc");
    if (bad) return fail(MSG.options, f.querySelector('input[name="option"]'));
  }
  if (f.threshold && type === "RANGE") {
    const t = f.threshold.value.trim();
    if (!RE.digits.test(t) || +t < 1 || +t > 200) return fail(MSG.threshold, f.threshold);
  }

  const t1 = trimmed(f.condTarget), t2 = trimmed(f.condRule), t3 = trimmed(f.condEvidence);
  if (!t1 || !t2 || !t3 || t1.length > 100 || t2.length > 200 || t3.length > 100) return fail(MSG.template, f.condTarget);

  // 시간 규칙: 마감은 지금 + 1시간 이후, 시험 시작 이전 (datetime-local 값은 같은 형식이라 문자열 비교가 된다)
  const c = f.closeAt.value;
  if (!c) return fail(MSG.closeAt, f.closeAt);
  const minDate = new Date(Date.now() + 3600 * 1000);
  const pad = n => String(n).padStart(2, "0");
  const minLocal =
    minDate.getFullYear() + "-" + pad(minDate.getMonth() + 1) + "-" + pad(minDate.getDate()) +
    "T" + pad(minDate.getHours()) + ":" + pad(minDate.getMinutes());
  if (c < minLocal || c >= CLOSE_MAX) return fail(MSG.closeAt, f.closeAt);
  return true;
}

/* 예측 참여 */
function validateTrade(f) {
  if (!f.querySelector('input[name="optionId"]:checked')) return fail(MSG.option, null);
  const s = f.shares.value.trim();
  if (!RE.digits.test(s) || +s < 1 || +s > 50) return fail(MSG.shares, f.shares);
  if (f.memo.value.trim().length > 100) return fail(MSG.memo, f.memo);
  return true;
}

/* 판정 제안 (근거 이미지는 필수, jpg/jpeg/png, 5MB 이하) */
function validateResolve(f) {
  if (!f.querySelector('input[name="optionId"]:checked')) return fail(MSG.option, null);
  const file = f.evidence.files && f.evidence.files[0];
  if (!file) return fail(MSG.evidence, f.evidence);
  if (!/\.(jpe?g|png)$/i.test(file.name)) return fail(MSG.evidence, f.evidence);
  if (file.size > 5 * 1024 * 1024) return fail(MSG.fileTooLarge, f.evidence);
  if (f.note.value.trim().length > 200) return fail(MSG.note, f.note);
  return true;
}

/* 이의: 사유 10~200자 */
function validateDispute(f) {
  const r = f.reason.value.trim();
  if (r.length < 10 || r.length > 200) return fail(MSG.disputeReason, f.reason);
  return true;
}

/* 시장 개설 폼: 유형에 따라 입력 영역 전환, 선택지 추가 */
document.addEventListener("DOMContentLoaded", function () {
  const form = document.getElementById("marketForm");
  if (!form) return;
  const choice = document.getElementById("areaChoice"), range = document.getElementById("areaRange");
  function sync() {
    const el = form.querySelector('input[name="type"]:checked');
    const t = el ? el.value : "YESNO";
    if (choice) choice.hidden = t !== "CHOICE";
    if (range) range.hidden = t !== "RANGE";
  }
  form.querySelectorAll('input[name="type"]').forEach(r => r.addEventListener("change", sync));
  sync();
  const add = document.getElementById("addOption"), list = document.getElementById("optionList");
  if (add && list) add.addEventListener("click", function () {
    const n = list.querySelectorAll('input[name="option"]').length;
    if (n >= 5) { add.disabled = true; return; }
    const i = list.firstElementChild.cloneNode();
    i.value = "";
    list.appendChild(i);
    if (n + 1 >= 5) add.disabled = true;
    i.focus();
  });
});
