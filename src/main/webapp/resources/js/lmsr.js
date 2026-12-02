/* 예측 미리보기. 서버(Lmsr.java)와 같은 공식이다.
 * 실제 차감액은 서버의 costToBuy() 가 다시 계산하며, 올림 방식을 맞췄지만 1P 차이가 날 수 있다. */
(function () {
  if (typeof Q === "undefined" || typeof B === "undefined") return;
  const form = document.getElementById("tradeForm");
  if (!form) return;

  function lse(q) {
    const m = Math.max.apply(null, q.map(x => x / B));
    return m + Math.log(q.reduce((s, x) => s + Math.exp(x / B - m), 0));
  }
  function cost(q) { return 100 * B * lse(q); }
  function price(q, k) { return Math.exp(q[k] / B - lse(q)); }

  const costEl = document.getElementById("pvCost");
  const probEl = document.getElementById("pvProb");
  const winEl = document.getElementById("pvWin");

  function update() {
    const picked = form.querySelector('input[name="optionId"]:checked');
    const n = parseInt(form.shares.value, 10);
    if (!picked || !(n >= 1 && n <= 50)) { costEl.textContent = "-"; probEl.textContent = "-"; winEl.textContent = "-"; return; }
    const k = parseInt(picked.dataset.i, 10);
    const after = Q.slice();
    after[k] += n;
    const c = Math.ceil(cost(after) - cost(Q) - 1e-9);    // 서버와 같은 올림
    costEl.textContent = MSG.approx + c.toLocaleString() + MSG.costUnit;
    // 맞히면 1주당 100P 를 돌려받는다. 순이익 = 받는 금액 - 낸 비용
    const payout = n * 100;
    winEl.textContent = "+" + (payout - c).toLocaleString() + "P (" + payout.toLocaleString() + "P)";
    const now = price(Q, k), next = price(after, k);
    probEl.textContent = Math.round(now * 1000) / 10 + "% → " + Math.round(next * 1000) / 10 + "%";
  }

  form.addEventListener("input", update);
  form.addEventListener("change", update);
  update();
})();
