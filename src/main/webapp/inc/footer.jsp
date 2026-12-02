<%@ page pageEncoding="UTF-8" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<% Object visits = application.getAttribute("visitCount"); %>
</main>
<footer class="foot">
  <div class="wrap foot-in">
    <span class="foot-id"><strong>202110797 곽태호</strong></span>
    <span class="foot-note"><fmt:message key="notice.noCash" /></span>
    <span class="foot-visit"><fmt:message key="footer.visits" />
      <span class="num"><%= visits == null ? 0 : visits %></span></span>
  </div>
</footer>
<script src="<%= request.getContextPath() %>/resources/js/anime.min.js"></script>
<script src="<%= request.getContextPath() %>/resources/js/motion.js"></script>
</body>
</html>
