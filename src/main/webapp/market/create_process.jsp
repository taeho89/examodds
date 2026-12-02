<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.sql.*, java.time.*, java.util.*, examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/courseCheck.jsp" %>
<jsp:useBean id="market" class="examodds.dto.Market" scope="request" />
<jsp:setProperty name="market" property="*" />
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  if (!"POST".equals(request.getMethod())) {
    Web.go(conn, response, ctx + "/main.jsp");
    return;
  }
  int examId = market.getExamId();
  int editId = Access.toInt(request.getParameter("marketId"), 0);
  boolean edit = editId > 0;
  String back = ctx
      + "/market/create.jsp?"
      + (edit ? "marketId=" + editId : "examId=" + examId);
  // ---- 시험 (시작 전이어야 한다) ----
  Timestamp examAtTs = null;
  PreparedStatement pe =
      conn.prepareStatement(
          "SELECT exam_at FROM exam WHERE exam_id=? AND exam_at > NOW()");
  pe.setInt(1, examId);
  ResultSet re = pe.executeQuery();
  if (re.next()) examAtTs = re.getTimestamp(1);
  re.close();
  pe.close();
  if (examAtTs == null) {
    Web.go(conn, response,
        ctx + "/course/home.jsp?courseId=" + courseId + "&error=exam_started");
    return;
  }
  // ---- 서버 측 유효성 검사 ----
  String type = market.getType();
  String question =
      market.getQuestion(
          ) == null ? "" : market.getQuestion().trim();
  String target =
      market.getCondTarget(
          ) == null ? "" : market.getCondTarget().trim();
  String rule = market.getCondRule() == null ? "" : market.getCondRule().trim();
  String evid =
      market.getCondEvidence(
          ) == null ? "" : market.getCondEvidence().trim();
  List<String> choice = new ArrayList<>();
  String[] rawOpts = request.getParameterValues("option");
  if (rawOpts != null) {
    for (String o : rawOpts) {
      if (o != null && !o.trim().isEmpty()) choice.add(o.trim());
    }
  }
  String thr = request.getParameter("threshold");
  String err = null;
  if (!Validator.type(type)) err = "valid.type";
  else if (!Validator.question(question)) err = "valid.question";
  else if (!Validator.template(target, rule, evid)) err = "valid.template";
  else if (!edit && "CHOICE".equals(type) && !Validator.options(choice)) {
    err = "valid.options";
  }
  else if (!edit && "RANGE".equals(type) && !Validator.threshold(thr)) {
    err = "valid.threshold";
  }
  LocalDateTime closeAt = null;
  if (err == null) {
    try {
      String s = market.getCloseAt();
      closeAt = LocalDateTime.parse(s.length() == 16 ? s + ":00" : s);
    } catch (Exception ex) {
      closeAt = null;
    }
    LocalDateTime now = LocalDateTime.now(ZoneId.of("Asia/Seoul"));
    LocalDateTime examAt =
        examAtTs.toInstant(
            ).atZone(ZoneId.of("Asia/Seoul")).toLocalDateTime();
    if (!Validator.closeAt(closeAt, examAt, now)) err = "valid.closeAt";
  }
  if (err != null) {
    Web.go(conn, response, Web.withParam(back, "error", err));
    return;
  }
  String closeSql = closeAt.toLocalDate()
      + " "
      + String.format("%02d:%02d:00", closeAt.getHour(), closeAt.getMinute());
  if (edit) {
    // 수정: 개설자 본인, OPEN, 참여 0건일 때만 (질문·템플릿·마감 시각)
    PreparedStatement up =
        conn.prepareStatement(
            "UPDATE market m SET m.question=?, m.cond_target=?, "
                + "m.cond_rule=?, m.cond_evidence=?, m.close_at=? "
                + "WHERE m.market_id=? AND m.creator_id=? AND "
                + "m.status='OPEN' AND NOT EXISTS(SELECT 1 FROM trade t "
                + "WHERE t.market_id=m.market_id)");
    up.setString(1, question);
    up.setString(2, target);
    up.setString(3, rule);
    up.setString(4, evid);
    up.setString(5, closeSql);
    up.setInt(6, editId);
    up.setString(7, loginId);
    int n = up.executeUpdate();
    up.close();
    Web.go(conn, response,
        ctx + "/market/view.jsp?id=" + editId + (n == 1 ? "&msg=saved"
        : "&error=has_trades"));
    return;
  }
  // 같은 시험에 내가 연 시장은 5개까지
  PreparedStatement pc =
      conn.prepareStatement(
          "SELECT COUNT(*) FROM market WHERE exam_id=? AND creator_id=?");
  pc.setInt(1, examId);
  pc.setString(2, loginId);
  ResultSet rc = pc.executeQuery();
  rc.next();
  int mine = rc.getInt(1);
  rc.close();
  pc.close();
  if (mine >= 5) {
    Web.go(conn, response, Web.withParam(back, "error", "market_limit"));
    return;
  }
  // 선택지 코드: YESNO -> YES,NO / CHOICE -> 입력값 + ETC / RANGE -> GTE:n, LT:n
  List<String> labels = new ArrayList<>();
  if ("YESNO".equals(type)) {
    labels.add("YES");
    labels.add("NO");
  } else if ("CHOICE".equals(type)) {
    labels.addAll(choice);
    labels.add("ETC");
  } else {
    int n = Integer.parseInt(thr);
    labels.add("GTE:" + n);
    labels.add("LT:" + n);
    String unit = request.getParameter("unit");
    if (unit != null && unit.matches("점|개|문항") && rule.length() + 12 <= 200) {
      rule = rule + " (단위: " + unit + ")";
    }
  }
  conn.setAutoCommit(false);
  int newId;
  try {
    PreparedStatement ins =
        conn.prepareStatement("INSERT INTO market(exam_id, creator_id, type, "
            + "question, cond_target, cond_rule, cond_evidence, close_at) "
            + "VALUES(?,?,?,?,?,?,?,?)", Statement.RETURN_GENERATED_KEYS);
    ins.setInt(1, examId);
    ins.setString(2, loginId);
    ins.setString(3, type);
    ins.setString(4, question);
    ins.setString(5, target);
    ins.setString(6, rule);
    ins.setString(7, evid);
    ins.setString(8, closeSql);
    ins.executeUpdate();
    ResultSet gk = ins.getGeneratedKeys();
    gk.next();
    newId = gk.getInt(1);
    gk.close();
    ins.close();
    PreparedStatement po =
        conn.prepareStatement(
            "INSERT INTO market_option(market_id, label, sort_no) VALUES(?,?,?)");
    for (int i = 0; i < labels.size(); i++) {
      po.setInt(1, newId);
      po.setString(2, labels.get(i));
      po.setInt(3, i + 1);
      po.executeUpdate();
    }
    po.close();
    conn.commit();
  } catch (SQLException ex) {
    conn.rollback();
    throw ex;
  }
  Web.go(conn, response, ctx + "/market/view.jsp?id=" + newId + "&msg=created");
%>
