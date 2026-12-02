<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.util.*, examodds.util.*" %>
<%
  // 사용법: request 속성 "stats"(Stats.Result)를 먼저 넣고
  //   <jsp:include page="/inc/badge.jsp"><jsp:param name="mid" value="user02"/></jsp:include>
  // 배지는 포인트 총액이 아니라 적중 실적으로만 붙는다. 마우스를 올리면 근거 기록이 뜬다.
  Stats.Result bst = (Stats.Result) request.getAttribute("stats");
  String bmid = request.getParameter("mid");
  String blang = (String) session.getAttribute("lang");
  ResourceBundle brb = Labels.bundle(blang);
  if (bst != null && bmid != null) {
    for (String key : bst.badgesOf(bmid)) {
      String tip;
      if (Stats.SHARP.equals(key)) {
        int[] h = bst.hit(bmid);
        StringBuilder sb = new StringBuilder(Labels.msg(brb, "badge.tip.SHARP",
            h[0], h[1], bst.rate(bmid)));
        Map<String, int[]> eh = bst.examHits.get(bmid);
        if (eh != null) {
          for (Map.Entry<String, int[]> e : eh.entrySet()) {
            sb.append(
                " · ").append(e.getKey()).append(' ').append(e.getValue()[1]).append('/').append(e.getValue()[0]);
          }
        }
        tip = sb.toString();
      } else {
        tip = Labels.msg(brb, "badge.tip." + key);
      }
%><span class="badge b-<%= key %>" tabindex="0" data-tip="<%= Validator.escapeHtml(tip) %>"><%= Labels.msg(brb, "badge." + key) %></span><%
      }
      }
    %>
