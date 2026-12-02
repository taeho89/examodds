<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8"
    errorPage="/error/error.jsp" %>
<%@ page import="java.io.*, java.sql.*, java.util.*" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>
<%@ page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy" %>
<%@ page import="examodds.util.*" %>
<%@ include file="/inc/dbconn.jsp" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
  request.setCharacterEncoding("UTF-8");
  String ctx = request.getContextPath();
  if (!"POST".equals(request.getMethod())) {
    Web.go(conn, response, ctx + "/main.jsp");
    return;
  }
  // 업로드: 저장 폴더, 최대 5MB, UTF-8, 파일명 중복 시 자동 변경 (cos.jar)
  String saveDir = application.getRealPath("/upload/evidence");
  new File(saveDir).mkdirs();
  MultipartRequest multi;
  try {
    multi = new MultipartRequest(request, saveDir, 5 * 1024 * 1024, "UTF-8",
        new DefaultFileRenamePolicy());
  } catch (IOException tooLarge) {
    // 용량 초과: 5MB 를 넘으면 cos 가 IOException 을 던진다 (저장되기 전에 거절하므로 서버에 파일이 남지 않는다).
    // 본문은 multipart 라 getParameter 로 못 읽고, 변환본 cos2.jar 는 쿼리스트링이 있으면 HttpUtils(Servlet 6 에서 삭제)를
    // 호출하므로 폼 action 에 ?id= 를 붙일 수도 없다. 그래서 돌아갈 시장은 Referer 에서 읽는다.
    String ref = request.getHeader("Referer");
    java.util.regex.Matcher rm = ref == null ? null
        : java.util.regex.Pattern.compile("resolve\\.jsp\\?id=(\\d+)").matcher(ref);
    int refId = (rm != null && rm.find()) ? Integer.parseInt(rm.group(1)) : 0;
    Web.go(conn, response, refId > 0
        ? ctx + "/market/resolve.jsp?id=" + refId + "&error=file_too_large"
        : ctx + "/course/list.jsp?error=file_too_large");
    return;
  }
  // multipart 에서는 request.getParameter 가 아니라 multi.getParameter 를 쓴다
  int marketId = Access.toInt(multi.getParameter("marketId"), 0);
  int optionId = Access.toInt(multi.getParameter("optionId"), 0);
  String note = multi.getParameter("note");
  String saved = multi.getFilesystemName("evidence");
  File savedFile = saved == null ? null : new File(saveDir, saved);
  String back = ctx + "/market/resolve.jsp?id=" + marketId;
  String viewUrl = ctx + "/market/view.jsp?id=" + marketId;
  // 실패하면 업로드된 파일을 지운다
  String err = null;
  int courseId = Access.courseOfMarket(conn, marketId);
  if (courseId == 0 || Access.points(conn, loginId, courseId) < 0) {
    err = "not_enrolled";
  }
  else if (saved == null) err = "valid.evidence";
  else if (!Validator.evidenceExt(saved)) err = "bad_ext";
  else if (optionId == 0) err = "valid.option";
  else if (!Validator.note(note)) err = "valid.note";
  if (err == null) {
    MarketState.refresh(conn, marketId);
    PreparedStatement pm =
        conn.prepareStatement(
            "SELECT m.status, (e.exam_at <= NOW()), EXISTS(SELECT 1 FROM "
                + "market_option o WHERE o.option_id=? AND "
                + "o.market_id=m.market_id) "
                + "FROM market m JOIN exam e ON e.exam_id=m.exam_id WHERE "
                + "m.market_id=?");
    pm.setInt(1, optionId);
    pm.setInt(2, marketId);
    ResultSet rm = pm.executeQuery();
    if (!rm.next()) err = "not_found";
    else if (rm.getInt(2) != 1) err = "too_early";
    else if (!"CLOSED".equals(rm.getString(1))) err = "already_proposed";
    else if (rm.getInt(3) != 1) err = "bad_option";
    rm.close();
    pm.close();
  }
  if (err != null) {
    if (savedFile != null) savedFile.delete();
    Web.go(conn, response,
        Web.withParam("not_enrolled".equals(err) || "not_found".equals(err)
        ? ctx + "/course/list.jsp" : back, "error", err));
    return;
  }
  // 시장 상태를 바꾼다. 영향받은 행이 0 이면 다른 사람이 먼저 제안한 것이다.
  conn.setAutoCommit(false);
  try {
    PreparedStatement up =
        conn.prepareStatement(
            "UPDATE market SET status='PROPOSED' WHERE market_id=? AND "
                + "status='CLOSED'");
    up.setInt(1, marketId);
    int n = up.executeUpdate();
    up.close();
    if (n != 1) {
      conn.rollback();
      savedFile.delete();
      Web.go(conn, response, viewUrl + "&error=already_proposed");
      return;
    }
    PreparedStatement ins =
        conn.prepareStatement(
            "INSERT INTO resolution(market_id, proposer_id, option_id, "
                + "evidence, note, deadline) VALUES(?,?,?,?,?, NOW() + "
                + "INTERVAL 24 HOUR)");
    ins.setInt(1, marketId);
    ins.setString(2, loginId);
    ins.setInt(3, optionId);
    ins.setString(4, saved);
    String nt = note == null ? "" : note.trim();
    if (nt.isEmpty()) ins.setNull(5, Types.VARCHAR);
    else ins.setString(5, nt);
    ins.executeUpdate();
    ins.close();
    conn.commit();
  } catch (SQLException ex) {
    conn.rollback();
    savedFile.delete();
    throw ex;
  }
  Web.go(conn, response, viewUrl + "&msg=proposed");
%>
