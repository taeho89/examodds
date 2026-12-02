<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.util.*, examodds.util.*" %>
<%@ include file="/inc/i18n.jsp" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<jsp:include page="/inc/header.jsp">
  <jsp:param name="title" value="menu.mypage" />
  <jsp:param name="nav" value="mypage" />
</jsp:include>
<h1>
  <fmt:message key="menu.mypage" />
  <span class="muted"><%= Validator.escapeHtml(loginName) %></span>
</h1>
<%
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT c.course_id, c.name, c.semester, en.points FROM enrollment "
              + "en JOIN course c ON c.course_id=en.course_id WHERE "
              + "en.member_id=? ORDER BY en.joined_at");
  pc.setString(1, loginId);
  ResultSet rc = pc.executeQuery();
  List<Object[]> mine = new ArrayList<>();
  while (rc.next()) {
    mine.add(
        new Object[]{rc.getInt(1), rc.getString(2), rc.getString(3),
            rc.getLong(4)});
  }
  rc.close();
  pc.close();
  if (mine.isEmpty()) {
%>
  <p class="empty">
    <fmt:message key="main.noCourse" />
    <a href="<%= ctx %>/course/list.jsp"><fmt:message key="course.joinTitle"
        /></a>
  </p>
  <%
    }
    for (Object[] c : mine) {
      int cid = (Integer) c[0];
      MarketState.refreshCourse(conn, cid);
      Stats.Result st = Stats.compute(conn, cid);
      request.setAttribute("stats", st);
      List<Stats.Standing> rank = Stats.standings(conn, cid);
      Stats.Standing my = null;
      for (Stats.Standing sd : rank) if (sd.id.equals(loginId)) my = sd;
      int[] hit = st.hit(loginId);
      // 진행 중 포지션: 시장, 선택지, 보유 수량, 현재 확률, 정답이면 받을 P
      Map<Integer, List<int[]>> optQ = new HashMap<>();
      PreparedStatement pq =
          conn.prepareStatement(
              "SELECT o.market_id, o.option_id, o.q FROM market_option o JOIN "
                  + "market m ON m.market_id=o.market_id JOIN exam e ON "
                  + "e.exam_id=m.exam_id "
                  + "WHERE e.course_id=? AND m.status NOT IN "
                  + "('SETTLED','VOID') ORDER BY o.market_id, o.sort_no");
      pq.setInt(1, cid);
      ResultSet rq = pq.executeQuery();
      while (rq.next()) {
        optQ.computeIfAbsent(rq.getInt(1),
            k -> new ArrayList<>()).add(new int[]{rq.getInt(2), rq.getInt(3)});
      }
      rq.close();
      pq.close();
      PreparedStatement pp =
          conn.prepareStatement(
              "SELECT m.market_id, m.question, m.status, o.option_id, o.label, "
                  + "SUM(t.shares), SUM(t.cost) FROM trade t "
                  + "JOIN market m ON m.market_id=t.market_id JOIN exam e ON "
                  + "e.exam_id=m.exam_id JOIN market_option o ON "
                  + "o.option_id=t.option_id "
                  + "WHERE t.member_id=? AND e.course_id=? AND m.status NOT IN "
                  + "('SETTLED','VOID') "
                  + "GROUP BY m.market_id, m.question, m.status, o.option_id, "
                  + "o.label HAVING SUM(t.shares) <> 0 ORDER BY m.close_at");
      pp.setString(1, loginId);
      pp.setInt(2, cid);
      ResultSet rp = pp.executeQuery();
      List<Object[]> pos = new ArrayList<>();
      while (rp.next()) {
        List<int[]> oq = optQ.get(rp.getInt(1));
        int[] q = new int[oq.size()];
        int k = 0;
        for (int i = 0; i < q.length; i++) {
          q[i] = oq.get(i)[1];
          if (oq.get(i)[0] == rp.getInt(4)) k = i;
        }
        pos.add(
            new Object[]{rp.getInt(1), rp.getString(2), rp.getString(3),
                rp.getString(5), rp.getInt(6), Lmsr.prices(q)[k], rp.getLong(7)});
      }
      rp.close();
      pp.close();
      // 정산 내역: 정답 선택지 보유 수량 x 100P - 사용 포인트 (무효는 전액 환불이라 0)
      PreparedStatement ph =
          conn.prepareStatement(
              "SELECT m.market_id, m.question, m.status, e.title, SUM(t.cost), "
                  + "SUM(CASE WHEN t.option_id = m.result_option_id THEN "
                  + "t.shares ELSE 0 END) FROM trade t "
                  + "JOIN market m ON m.market_id=t.market_id JOIN exam e ON "
                  + "e.exam_id=m.exam_id "
                  + "WHERE t.member_id=? AND e.course_id=? AND m.status IN "
                  + "('SETTLED','VOID') GROUP BY m.market_id, m.question, "
                  + "m.status, e.title, e.exam_at ORDER BY e.exam_at DESC, "
                  + "m.market_id");
      ph.setString(1, loginId);
      ph.setInt(2, cid);
      ResultSet rh = ph.executeQuery();
      List<Object[]> hist = new ArrayList<>();
      while (rh.next()) {
        hist.add(
            new Object[]{rh.getInt(1), rh.getString(2), rh.getString(3),
                rh.getString(4), rh.getLong(5), rh.getLong(6)});
      }
      rh.close();
      ph.close();
  %>
  <section class="block mycourse">
    <div class="pagehead">
      <div>
        <p class="kicker"><%= c[2] %></p>
        <h2>
          <a href="<%= ctx %>/course/home.jsp?courseId=<%= cid %>"><%= Validator.escapeHtml((String) c[1]) %></a>
          <jsp:include page="/inc/badge.jsp">
            <jsp:param name="mid" value="<%= loginId %>" />
          </jsp:include>
        </h2>
      </div>
      <dl class="stats">
        <div>
          <dt><fmt:message key="course.points" /></dt>
          <dd class="num"><fmt:formatNumber value="<%= (Long) c[3] %>" />P</dd>
        </div>
        <div>
          <dt><fmt:message key="home.assets" /></dt>
          <dd class="num"><fmt:formatNumber
              value="<%= my == null ? 0L : my.assets %>" />P</dd>
        </div>
        <div>
          <dt><fmt:message key="home.rank" /></dt>
          <dd class="num">
            <%= my == null ? 0 : my.rank %><span class="muted">
              / <%= rank.size() %></span>
          </dd>
        </div>
        <div>
          <dt><fmt:message key="mypage.hitRate" /></dt>
          <dd class="num">
            <%= hit[0] == 0 ? "-" : st.rate(loginId) + "%" %><% if (hit[0] > 0) { %><span
                class="muted">
                (<%= hit[1] %>/<%= hit[0] %>)</span><% } %>
          </dd>
        </div>
      </dl>
    </div>
    <h3><fmt:message key="mypage.positions" /></h3>
    <% if (pos.isEmpty()) { %>
      <p class="empty small"><fmt:message key="mypage.noPositions" /></p>
    <% } else { %>
      <table class="tbl compact">
        <thead>
          <tr>
            <th><fmt:message key="market.question" /></th>
            <th><fmt:message key="mypage.option" /></th>
            <th class="r"><fmt:message key="mypage.shares" /></th>
            <th class="r"><fmt:message key="mypage.nowProb" /></th>
            <th class="r"><fmt:message key="mypage.ifWin" /></th>
          </tr>
        </thead>
        <tbody>
          <% for (Object[] p : pos) { %>
            <tr>
              <td class="q">
                <a href="<%= ctx %>/market/view.jsp?id=<%= p[0] %>"><%= Validator.escapeHtml((String) p[1]) %></a>
                <span class="tag s-<%= p[2] %>"><%= Labels.msg(rb, "status." + p[2]) %></span>
              </td>
              <td><%= Labels.option(rb, (String) p[3]) %></td>
              <td class="r num"><%= p[4] %></td>
              <td class="r num"><%= Labels.pct((Double) p[5]) %>%</td>
              <td class="r num"><fmt:formatNumber
                  value="<%= (long) (Integer) p[4] * Lmsr.UNIT %>" />P</td>
            </tr>
          <% } %>
        </tbody>
      </table>
    <% } %>
    <h3><fmt:message key="mypage.history" /></h3>
    <% if (hist.isEmpty()) { %>
      <p class="empty small"><fmt:message key="mypage.noHistory" /></p>
    <% } else { %>
      <table class="tbl compact">
        <thead>
          <tr>
            <th><fmt:message key="market.question" /></th>
            <th><fmt:message key="market.status" /></th>
            <th class="r"><fmt:message key="mypage.spent" /></th>
            <th class="r"><fmt:message key="mypage.net" /></th>
          </tr>
        </thead>
        <tbody>
          <%
            for (Object[] h : hist) {
              boolean isVoid = "VOID".equals(h[2]);
              long net = isVoid ? 0 : (Long) h[5] * Lmsr.UNIT - (Long) h[4];
          %>
            <tr>
              <td class="q">
                <a href="<%= ctx %>/market/view.jsp?id=<%= h[0] %>"><%= Validator.escapeHtml((String) h[1]) %></a>
                <span class="muted"><%= Validator.escapeHtml((String) h[3]) %></span>
              </td>
              <td>
                <span class="tag s-<%= h[2] %>"><%= Labels.msg(rb, "status." + h[2]) %></span>
              </td>
              <td class="r num"><fmt:formatNumber value="<%= (Long) h[4] %>"
                  />P</td>
              <td class="r num <%= net > 0 ? "plus" : (net < 0 ? "minus" : "") %>"><%= net > 0 ? "+" : "" %><fmt:formatNumber
                  value="<%= net %>" />P</td>
            </tr>
          <% } %>
        </tbody>
      </table>
    <% } %>
  </section>
<% } %>
<p class="note"><fmt:message key="notice.noCash" /></p>
<% conn.close(); %>
<%@ include file="/inc/footer.jsp" %>
