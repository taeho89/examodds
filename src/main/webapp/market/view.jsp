<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*, examodds.dto.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<%!
  // 선언문 태그: 확률을 막대 색조로 바꾸는 헬퍼 (높으면 hi, 낮으면 lo)
  private String tone(double p) {
    return p >= 0.65 ? "hi" : (p <= 0.35 ? "lo" : "mid");
  }
%>
<jsp:useBean id="market" class="examodds.dto.Market" scope="request" />
<%
  int marketId = Access.toInt(request.getParameter("id"), 0);
  MarketState.refresh(conn, marketId);
  // 시각에 따라 OPEN->CLOSED, PROPOSED->SETTLED 를 이 자리에서 적용
  // ---- 시장 ----
  int examId = 0;
  String examTitle = "";
  boolean examPast = false;
  Timestamp examAt = null;
  PreparedStatement pm =
      conn.prepareStatement(
          "SELECT m.exam_id, m.creator_id, cm.name, m.type, m.question, "
              + "m.cond_target, m.cond_rule, m.cond_evidence, m.close_at, "
              + "m.status, "
              + "IFNULL(m.result_option_id,0), m.report_count, e.title, "
              + "e.exam_at, (e.exam_at <= NOW()) "
              + "FROM market m JOIN exam e ON e.exam_id=m.exam_id JOIN "
              + "member cm ON cm.id=m.creator_id WHERE m.market_id=?");
  pm.setInt(1, marketId);
  ResultSet rm = pm.executeQuery();
  if (!rm.next()) {
    rm.close();
    pm.close();
    conn.close();
    response.sendRedirect(
        ctx
            + "/course/home.jsp?courseId="
            + courseId
            + "&error=not_found");
    return;
  }
  market.setId(marketId);
  examId = rm.getInt(1);
  market.setExamId(examId);
  market.setCreatorId(rm.getString(2));
  market.setCreatorName(rm.getString(3));
  market.setType(rm.getString(4));
  market.setQuestion(rm.getString(5));
  market.setCondTarget(rm.getString(6));
  market.setCondRule(rm.getString(7));
  market.setCondEvidence(rm.getString(8));
  market.setCloseTime(rm.getTimestamp(9));
  market.setStatus(rm.getString(10));
  market.setResultOptionId(rm.getInt(11));
  market.setReportCount(rm.getInt(12));
  examTitle = rm.getString(13);
  examAt = rm.getTimestamp(14);
  examPast = rm.getInt(15) == 1;
  rm.close();
  pm.close();
  String status = market.getStatus();
  boolean isCreator = loginId.equals(market.getCreatorId());
  // ---- 선택지와 확률 ----
  List<Option> opts = new ArrayList<>();
  PreparedStatement po =
      conn.prepareStatement(
          "SELECT option_id, label, q, sort_no FROM market_option WHERE "
              + "market_id=? ORDER BY sort_no");
  po.setInt(1, marketId);
  ResultSet ro = po.executeQuery();
  while (ro.next()) {
    Option o = new Option();
    o.setId(ro.getInt(1));
    o.setMarketId(marketId);
    o.setLabel(ro.getString(2));
    o.setQ(ro.getInt(3));
    o.setSortNo(ro.getInt(4));
    opts.add(o);
  }
  ro.close();
  po.close();
  int[] q = new int[opts.size()];
  for (int i = 0; i < q.length; i++) q[i] = opts.get(i).getQ();
  double[] prob = Lmsr.prices(q);
  // ---- 내 보유 (보유 수량 테이블은 따로 없고 trade 를 합산한다) ----
  Map<Integer, Integer> held = new HashMap<>();
  long mySpent = 0;
  PreparedStatement ph =
      conn.prepareStatement(
          "SELECT option_id, SUM(shares), SUM(cost) FROM trade WHERE "
              + "market_id=? AND member_id=? GROUP BY option_id");
  ph.setInt(1, marketId);
  ph.setString(2, loginId);
  ResultSet rh = ph.executeQuery();
  while (rh.next()) {
    held.put(rh.getInt(1), rh.getInt(2));
    mySpent += rh.getLong(3);
  }
  rh.close();
  ph.close();
  // ---- 참여자 수, 이 시험 참여 여부(메모 열람권), 거래 수 ----
  int participants = 0, tradeCount = 0;
  boolean joinedExam = false;
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT COUNT(DISTINCT member_id), COUNT(*) FROM trade WHERE "
              + "market_id=?");
  pc.setInt(1, marketId);
  ResultSet rc = pc.executeQuery();
  if (rc.next()) {
    participants = rc.getInt(1);
    tradeCount = rc.getInt(2);
  }
  rc.close();
  pc.close();
  PreparedStatement pj =
      conn.prepareStatement(
          "SELECT 1 FROM trade t JOIN market m ON m.market_id=t.market_id "
              + "WHERE m.exam_id=? AND t.member_id=? LIMIT 1");
  pj.setInt(1, examId);
  pj.setString(2, loginId);
  ResultSet rj = pj.executeQuery();
  joinedExam = rj.next();
  rj.close();
  pj.close();
  // ---- 판정 제안과 이의 ----
  int resId = 0, resOption = 0, disputeCount = 0;
  String resBy = null, resById = null, resEvidence = null, resNote = null,
      resStatus = null;
  Timestamp resDeadline = null;
  boolean iDisputed = false;
  PreparedStatement pr =
      conn.prepareStatement(
          "SELECT r.resolution_id, r.option_id, r.proposer_id, pm.name, "
              + "r.evidence, r.note, r.deadline, r.status "
              + "FROM resolution r JOIN member pm ON pm.id=r.proposer_id "
              + "WHERE r.market_id=? ORDER BY r.resolution_id DESC LIMIT 1");
  pr.setInt(1, marketId);
  ResultSet rr = pr.executeQuery();
  if (rr.next()) {
    resId = rr.getInt(1);
    resOption = rr.getInt(2);
    resById = rr.getString(3);
    resBy = rr.getString(4);
    resEvidence = rr.getString(5);
    resNote = rr.getString(6);
    resDeadline = rr.getTimestamp(7);
    resStatus = rr.getString(8);
  }
  rr.close();
  pr.close();
  List<String[]> disputes = new ArrayList<>();
  // {이름, 사유, id}
  if (resId > 0) {
    PreparedStatement pd =
        conn.prepareStatement(
            "SELECT d.member_id, dm.name, d.reason FROM dispute d JOIN "
                + "member dm ON dm.id=d.member_id WHERE d.resolution_id=? "
                + "ORDER BY d.created_at");
    pd.setInt(1, resId);
    ResultSet rd = pd.executeQuery();
    while (rd.next()) {
      disputes.add(
          new String[]{rd.getString(2), rd.getString(3), rd.getString(1)});
      if (loginId.equals(rd.getString(1))) iDisputed = true;
    }
    rd.close();
    pd.close();
    disputeCount = disputes.size();
  }
  boolean iReported = false;
  PreparedStatement pq =
      conn.prepareStatement(
          "SELECT 1 FROM report WHERE market_id=? AND member_id=?");
  pq.setInt(1, marketId);
  pq.setString(2, loginId);
  ResultSet rq = pq.executeQuery();
  iReported = rq.next();
  rq.close();
  pq.close();
  // ---- 근거 메모 피드: 이 시험에서 한 번 이상 예측한 사람에게만 보인다 ----
  List<Object[]> feed = new ArrayList<>();
  // {id, name, optionLabel, shares, memo, time}
  if (joinedExam) {
    PreparedStatement pf =
        conn.prepareStatement(
            "SELECT t.member_id, fm.name, o.label, t.shares, t.memo, "
                + "t.created_at FROM trade t "
                + "JOIN member fm ON fm.id=t.member_id JOIN market_option o "
                + "ON o.option_id=t.option_id "
                + "WHERE t.market_id=? AND t.memo IS NOT NULL ORDER BY "
                + "t.trade_id DESC LIMIT 30");
    pf.setInt(1, marketId);
    ResultSet rf = pf.executeQuery();
    while (rf.next()) {
      feed.add(
          new Object[]{rf.getString(1), rf.getString(2), rf.getString(3),
              rf.getInt(4), rf.getString(5), rf.getTimestamp(6)});
    }
    rf.close();
    pf.close();
  }
  request.setAttribute("stats", Stats.compute(conn, courseId));
  // ---- 쿠키: 최근 본 시장(recent, 7일, '-' 로 이은 id 최대 5개), 마지막 예측 수량(lastShares) ----
  List<String> recent = new ArrayList<>();
  int lastShares = 5;
  Cookie[] cks = request.getCookies();
  if (cks != null) for (Cookie c : cks) {
    if ("recent".equals(c.getName()) && c.getValue().matches("[0-9-]{1,40}")) {
      recent.addAll(Arrays.asList(c.getValue().split("-")));
    }
    if ("lastShares".equals(c.getName()) && Validator.shares(c.getValue())) {
      lastShares = Integer.parseInt(c.getValue());
    }
  }
  recent.remove(String.valueOf(marketId));
  recent.add(0, String.valueOf(marketId));
  while (recent.size() > 5) recent.remove(recent.size() - 1);
  Cookie rc2 = new Cookie("recent", String.join("-", recent));
  rc2.setMaxAge(60 * 60 * 24 * 7);
  rc2.setPath(ctx);
  response.addCookie(rc2);
  boolean open = "OPEN".equals(status);
  boolean canEdit = isCreator && open && tradeCount == 0;
%>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="market.detail" />
  <jsp:param name="nav" value="courses" />
</jsp:include>
<p class="crumb">
  <a href="<%= ctx %>/course/home.jsp?courseId=<%= courseId %>&examId=<%= examId %>"><fmt:message
      key="home.board" /></a>
  /
  <a href="list.jsp?examId=<%= examId %>"><%= Validator.escapeHtml(examTitle) %></a>
</p>
<article class="mkt">
  <header class="mkt-head">
    <% if ("SETTLED".equals(status) || "VOID".equals(status)) { %>
      <span class="stamp <%= status %>"><%= Labels.msg(rb, "status." + status) %></span>
    <% } %>
    <div class="tags">
      <span class="tag s-<%= status %>"><%= Labels.msg(rb, "status." + status) %></span>
      <span class="muted"><%= Labels.msg(rb, "type." + market.getType()) %></span>
    </div>
    <h1><jsp:getProperty name="market" property="questionHtml" /></h1>
    <p class="meta">
      <jsp:getProperty name="market" property="creatorNameHtml" />
      <jsp:include page="/inc/badge.jsp">
        <jsp:param name="mid" value="<%= market.getCreatorId() %>" />
      </jsp:include>
      <span class="tag owner"><fmt:message key="market.creator" /></span>
      · <fmt:message key="market.closeAt" /> <fmt:formatDate
          value="<%= market.getCloseTime() %>" type="both" dateStyle="medium"
          timeStyle="short" />
      <% if (open) { %>
        <span class="muted">(<%= Labels.remaining(rb, market.getCloseTime()) %>)</span>
      <% } %>
      · <fmt:message key="market.participants" />
      <span class="num"><%= participants %></span>
    </p>
  </header>
  <section class="rule">
    <h2><fmt:message key="market.template" /></h2>
    <dl class="kv">
      <dt><fmt:message key="market.condTarget" /></dt>
      <dd><jsp:getProperty name="market" property="condTargetHtml" /></dd>
      <dt><fmt:message key="market.condRule" /></dt>
      <dd><jsp:getProperty name="market" property="condRuleHtml" /></dd>
      <dt><fmt:message key="market.condEvidence" /></dt>
      <dd><jsp:getProperty name="market" property="condEvidenceHtml" /></dd>
    </dl>
  </section>
  <% if ("HIDDEN".equals(status)) { %>
    <p class="flash error"><fmt:message key="market.hiddenNote" /></p>
  <% } %>
  <section class="odds">
    <h2><fmt:message key="market.forecast" /></h2>
    <% if (open) { %>
      <form action="trade_process.jsp" method="post"
          onsubmit="return validateTrade(this)" id="tradeForm">
        <input type="hidden" name="marketId" value="<%= marketId %>">
      <% } %>
      <ul class="opts">
        <%
          for (int i = 0; i < opts.size(); i++) {
            Option o = opts.get(i);
            double p = prob[i];
            String lb = o.getLabel();
            boolean won = "SETTLED".equals(status)
                && o.getId() == market.getResultOptionId();
            int mine = held.getOrDefault(o.getId(), 0);
        %>
          <li class="opt <%= tone(p) %><%= won ? " won" : "" %>">
            <label class="opt-name">
              <% if (open) { %>
                <input type="radio" name="optionId" value="<%= o.getId() %>"
                    data-i="<%= i %>" <%= i == 0 ? "checked" : "" %>>
              <% } %>
              <span class="lbl">
                <% if (lb.startsWith("GTE:") || lb.startsWith("LT:")) { %><fmt:message
                    key='<%= "option." + lb.substring(0, lb.indexOf(":")) %>'><fmt:param
                    value='<%= lb.substring(lb.indexOf(":") + 1) %>'
                    /></fmt:message>
                <% } else if (o.isCode()) { %><fmt:message
                    key='<%= "option." + lb %>' />
                <% } else { %><%= Validator.escapeHtml(lb) %><% } %>
              </span>
              <% if (won) { %>
                <span class="tag s-SETTLED"><fmt:message key="market.correct"
                    /></span>
              <% } %>
            </label>
            <span class="bar <%= tone(p) %>"><i
                style="width:<%= Labels.pct(p) %>%"></i></span>
            <span class="num pct"><fmt:formatNumber value="<%= p %>"
                type="percent" maxFractionDigits="0" /></span>
            <span class="hold"><% if (mine != 0) { %><fmt:message
                key="market.held"><fmt:param value="<%= mine %>"
                /></fmt:message><% } %></span>
          </li>
        <% } %>
      </ul>
      <% if (open) { %>
        <div class="ticket">
          <label class="field sm"><span><fmt:message key="market.shares"
              /></span>
            <input type="number" name="shares" value="<%= lastShares %>" min="1"
                max="50" step="1"></label>
          <label class="field grow"><span><fmt:message key="market.memo"
              /></span>
            <input type="text" name="memo" maxlength="100"
                placeholder="<fmt:message key='market.memoHint' />"></label>
          <div class="preview" aria-live="polite">
            <div>
              <fmt:message key="market.cost" />
              <b class="num" id="pvCost">-</b>
            </div>
            <div>
              <fmt:message key="market.after" />
              <b class="num" id="pvProb">-</b>
            </div>
            <div>
              <fmt:message key="market.win" />
              <b class="num plus" id="pvWin">-</b>
            </div>
          </div>
          <button type="submit" class="btn primary"><fmt:message
              key="market.predict" /></button>
        </div>
        <p class="note">
          <fmt:message key="market.previewNote" /> · <fmt:message
              key="market.wallet" />
          <span class="num"><fmt:formatNumber value="<%= myPoints %>" />P</span>
        </p>
      </form>
      <script>

        // 서버가 계산한 현재 q 배열. 같은 공식으로 미리보기를 계산한다 (실제 차감액은 서버가 다시 계산).
        const Q = [<% for (int i = 0; i < q.length; i++) { %><%= i > 0 ? "," : "" %><%= q[i] %><% } %>], B = <%= Lmsr.B %>;

      </script>
    <% } %>
    <%
      List<double[]> hist = Chart.history(conn, marketId, opts.size());
      List<String> optNames = new ArrayList<>();
      for (Option o : opts) optNames.add(Labels.option(rb, o.getLabel()));
    %>
    <% if (hist.size() > 1) { %>
      <figure class="trend">
        <figcaption><fmt:message key="market.trend" /></figcaption>
        <%= Chart.big(hist, optNames) %>
        <p class="note"><fmt:message key="market.trendNote" /></p>
      </figure>
    <% } %>
    <% if (!held.isEmpty()) { %>
      <p class="note"><fmt:message key="market.mySpent"><fmt:param
          value="<%= mySpent %>" /></fmt:message></p>
    <% } %>
  </section>
  <%-- 판정 영역 --%>
  <% if ("CLOSED".equals(status)) { %>
    <section class="judge">
      <h2><fmt:message key="resolve.title" /></h2>
      <% if (examPast) { %>
        <p><fmt:message key="resolve.canPropose" /></p>
        <p>
          <a class="btn primary"
              href="resolve.jsp?id=<%= marketId %>"><fmt:message
              key="resolve.propose" /></a>
        </p>
      <% } else { %>
        <p class="muted"><fmt:message
            key="resolve.waitExam"><fmt:param><fmt:formatDate
            value="<%= examAt %>" type="both" dateStyle="medium"
            timeStyle="short" /></fmt:param></fmt:message></p>
      <% } %>
    </section>
  <% } %>
  <%
    if (resId > 0
        && ("PROPOSED".equals(status) || "DISPUTED".equals(status)
        || "SETTLED".equals(status))) {
      String optLabel = "";
      for (Option o : opts) {
        if (o.getId() == resOption) optLabel = Labels.option(rb, o.getLabel());
      }
  %>
    <section class="judge">
      <h2><fmt:message key="resolve.proposal" /></h2>
      <div class="proposal">
        <% if (resEvidence != null) { %>
          <a class="evid"
              href="<%= ctx %>/upload/evidence/<%= Validator.escapeHtml(resEvidence) %>"
              target="_blank" rel="noopener">
            <img src="<%= ctx %>/upload/evidence/<%= Validator.escapeHtml(resEvidence) %>"
                alt="<fmt:message key='resolve.evidence' />"></a>
        <% } %>
        <div>
          <p>
            <fmt:message key="resolve.proposedResult" />
            <strong><%= optLabel %></strong>
            <span class="muted">· <%= Validator.escapeHtml(resBy) %>
              <jsp:include page="/inc/badge.jsp">
                <jsp:param name="mid" value="<%= resById %>" />
              </jsp:include>
            </span>
          </p>
          <% if (resNote != null && !resNote.isEmpty()) { %>
            <p class="quote"><%= Validator.escapeHtml(resNote) %></p>
          <% } %>
          <% if ("PROPOSED".equals(status)) { %>
            <p class="muted"><fmt:message key="resolve.deadline" />
            <fmt:formatDate value="<%= resDeadline %>" type="both"
                dateStyle="medium" timeStyle="short" />
                (<%= Labels.remaining(rb, resDeadline) %>)</p>
          <% } else if ("DISPUTED".equals(status)) { %>
            <p class="flash msg"><fmt:message key="resolve.disputedNote" /></p>
          <% } %>
          <p class="muted"><fmt:message key="resolve.disputeCount"><fmt:param
              value="<%= disputeCount %>" /><fmt:param
              value="<%= MarketState.DISPUTE_LIMIT %>" /></fmt:message></p>
        </div>
      </div>
      <% if (!disputes.isEmpty()) { %>
        <ul class="disputes">
          <% for (String[] d : disputes) { %>
            <li>
              <strong><%= Validator.escapeHtml(d[0]) %></strong>
              <%= Validator.escapeHtml(d[1]) %>
            </li>
          <% } %>
        </ul>
      <% } %>
      <% if ("PROPOSED".equals(status) && !resById.equals(loginId) && !iDisputed) { %>
        <form action="dispute_process.jsp" method="post"
            onsubmit="return validateDispute(this)" class="dispute-form">
          <input type="hidden" name="marketId" value="<%= marketId %>">
          <label class="field"><span><fmt:message key="resolve.disputeReason"
              /></span>
            <textarea name="reason" rows="2" maxlength="200"
                placeholder="<fmt:message key='resolve.disputeHint' />"></textarea>
          </label>
          <button type="submit" class="btn"><fmt:message key="resolve.dispute"
              /></button>
        </form>
      <% } else if ("PROPOSED".equals(status) && iDisputed) { %>
        <p class="muted"><fmt:message key="resolve.alreadyDisputed" /></p>
      <% } else if ("PROPOSED".equals(status) && resById.equals(loginId)) { %>
        <p class="muted"><fmt:message key="resolve.ownProposal" /></p>
      <% } %>
    </section>
  <% } %>
  <%
    if ("SETTLED".equals(status) || "VOID".equals(status)) {
      int win = held.getOrDefault(market.getResultOptionId(), 0);
  %>
    <section class="judge">
      <h2><fmt:message key="resolve.result" /></h2>
      <% if ("VOID".equals(status)) { %>
        <p><fmt:message key="resolve.voidNote" /></p>
        <% if (mySpent > 0) { %>
          <p><fmt:message key="resolve.refunded"><fmt:param
              value="<%= mySpent %>" /></fmt:message></p>
        <% } %>
      <% } else if (!held.isEmpty()) { %>
        <p>
          <fmt:message key="resolve.myResult"><fmt:param
              value="<%= (long) win * Lmsr.UNIT %>" /><fmt:param
              value="<%= mySpent %>" /></fmt:message>
          <strong class="<%= (long) win * Lmsr.UNIT - mySpent >= 0 ? "plus" : "minus" %>"><%= (long) win * Lmsr.UNIT - mySpent >= 0 ? "+" : "" %><%= (long) win * Lmsr.UNIT - mySpent %>P</strong>
        </p>
      <% } else { %>
        <p class="muted"><fmt:message key="resolve.notJoined" /></p>
      <% } %>
    </section>
  <% } %>
  <section class="feed">
    <h2><fmt:message key="memo.feed" /></h2>
    <% if (!joinedExam) { %>
      <p class="locked-box"><fmt:message key="memo.lockedLong" /></p>
    <% } else if (feed.isEmpty()) { %>
      <p class="empty small"><fmt:message key="memo.none" /></p>
    <% } else { %>
      <ul class="memos">
        <% for (Object[] f : feed) { %>
          <li>
            <p class="memo-text"><%= Validator.escapeHtml((String) f[4]) %></p>
            <p class="memo-by">
              <strong><%= Validator.escapeHtml((String) f[1]) %></strong>
              <jsp:include page="/inc/badge.jsp">
                <jsp:param name="mid" value="<%= (String) f[0] %>" />
              </jsp:include>
              <span class="muted"><%= Labels.option(rb, (String) f[2]) %> ·
              <fmt:message key="market.sharesUnit"><fmt:param
                  value="<%= (Integer) f[3] %>" /></fmt:message> ·
                  <fmt:formatDate value="<%= (Timestamp) f[5] %>" type="both"
                  dateStyle="short" timeStyle="short" /></span>
            </p>
          </li>
        <% } %>
      </ul>
    <% } %>
  </section>
  <footer class="mkt-foot">
    <% if (canEdit) { %>
      <a class="btn" href="create.jsp?marketId=<%= marketId %>"><fmt:message
          key="market.edit" /></a>
      <form action="delete_process.jsp" method="post" class="inline"
          onsubmit="return confirm('<fmt:message key="market.deleteConfirm"
          />')">
        <input type="hidden" name="marketId" value="<%= marketId %>">
        <button type="submit" class="btn danger"><fmt:message
            key="market.delete" /></button>
      </form>
    <% } else if (isCreator && open) { %>
      <span class="muted"><fmt:message key="market.lockedEdit" /></span>
    <% } %>
    <% if (open && !isCreator && !iReported) { %>
      <form action="report_process.jsp" method="post" class="inline report">
        <input type="hidden" name="marketId" value="<%= marketId %>">
        <label class="sr"><fmt:message key="report.reason" /></label>
        <select name="reason">
          <option value="UNJUDGEABLE"><fmt:message key="report.UNJUDGEABLE"
              /></option>
          <option value="OBVIOUS"><fmt:message key="report.OBVIOUS" /></option>
          <option value="DUPLICATE"><fmt:message key="report.DUPLICATE"
              /></option>
          <option value="INAPPROPRIATE"><fmt:message key="report.INAPPROPRIATE"
              /></option>
        </select>
        <button type="submit" class="btn small"><fmt:message key="report.submit"
            /></button>
      </form>
    <% } else if (iReported) { %>
      <span class="muted"><fmt:message key="report.done" /></span>
    <% } %>
  </footer>
</article>
<script>

  const MSG = {
    shares: "<fmt:message key='valid.shares' />",
    option: "<fmt:message key='valid.option' />",
    memo: "<fmt:message key='valid.memo' />",
    disputeReason: "<fmt:message key='valid.dispute' />",
    costUnit: "P",
    approx: "<fmt:message key='market.approx' />"
  };

</script>
<script src="<%= ctx %>/resources/js/validation.js"></script>
<script src="<%= ctx %>/resources/js/lmsr.js"></script>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
