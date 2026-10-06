<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	/* 화면에 찍는 값에서 HTML 을 막는다 */
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	/* 골라 둔 값인지 (체크 상태 유지용) */
	static boolean has(String[] arr, String v) {
		if (arr == null) return false;
		for (int i = 0; i < arr.length; i++) if (arr[i].equals(v)) return true;
		return false;
	}
%>
<%
/* 화면 6-1 · 돌보미 검색   담당 : 케어 ②
   기능 : SCH-05 / 테이블 : caregiver, caregiver_option, member
   ── 요청서 없이 그냥 둘러보는 화면. 점수는 나오지 않는다(요청서가 있어야 계산된다).
   ── 승인 완료 · 활동 중인 돌보미만 나오고, 이름은 성만 보인다(실명은 매칭 확정 뒤에 공개). */
request.setAttribute("menu",  "care");
request.setAttribute("title", "돌보미 찾기");

String   region  = request.getParameter("region");
String[] targets = request.getParameterValues("target");
String[] tasks   = request.getParameterValues("task");
String[] days    = request.getParameterValues("day");
String   exp     = request.getParameter("exp");          // 경험 상황 태그 코드 (태그 화면·게시글에서 넘어온다)
if (exp != null && !exp.matches("[A-Za-z0-9_]+")) exp = null;
String   sort    = request.getParameter("sort");
if (!"career".equals(sort) && !"pay".equals(sort)) sort = "rating";

int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e) {}
final int PER = 9;

CaregiverMgr mgr = new CaregiverMgr();
int total     = mgr.countList(region, targets, tasks, days, exp);
int totalPage = Math.max(1, (total + PER - 1) / PER);
if (nowPage < 1) nowPage = 1;
if (nowPage > totalPage) nowPage = totalPage;
Vector<CaregiverBean> list = mgr.listSearch(region, targets, tasks, days, exp, sort, (nowPage - 1) * PER, PER);

/* 정렬·쪽 이동 링크에 붙일 검색 조건 */
StringBuilder qb = new StringBuilder();
if (region != null && !"".equals(region)) qb.append("&region=").append(URLEncoder.encode(region, "UTF-8"));
if (targets != null) for (String v : targets) qb.append("&target=").append(URLEncoder.encode(v, "UTF-8"));
if (tasks   != null) for (String v : tasks)   qb.append("&task=").append(URLEncoder.encode(v, "UTF-8"));
if (days    != null) for (String v : days)    qb.append("&day=").append(URLEncoder.encode(v, "UTF-8"));
if (exp     != null) qb.append("&exp=").append(URLEncoder.encode(exp, "UTF-8"));
String cond = qb.toString();

String[] regionOpt = { "해운대구","수영구","남구","동래구","연제구","부산진구","금정구","북구",
                       "사상구","사하구","강서구","서구","중구","동구","영도구","기장군" };
String[][] targetOpt = { {"SENIOR","어르신"}, {"DISABLED","장애가 있는 가족"}, {"INFANT","아이"} };
String[] taskOpt = { "식사 보조", "병원 동행", "투약 확인", "이동·외출 보조", "목욕·위생 보조", "말벗·산책", "야간 돌봄" };
String[] dayName = { "월","화","수","목","금","토","일" };
Vector<TagBean> sitTags = new TagMgr().listTag("SITUATION");        // 경험 상황 태그 선택지
%>
<% PageText pageTxt = new PageText("care/caregiverlist", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px;display:flex;gap:22px;align-items:flex-start}
.filter{width:262px;flex:none;background:#fff;border:1px solid var(--line);
  border-radius:var(--r-lg);padding:22px;position:sticky;top:98px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.filter h3{margin:0 0 16px;font-size:15px}
.fg{margin-bottom:20px}
.fg h4{margin:0 0 9px;font-size:13px;color:var(--sub);font-weight:700}
.fg label{display:flex;align-items:center;gap:8px;font-size:14px;color:#44544f;
  padding:5px 0;cursor:pointer}
.filter .btn{width:100%}
.cards{flex:1;min-width:0}
.ch{display:flex;align-items:center;margin-bottom:14px}
.ch .cnt{font-size:14px;color:var(--sub)}
.ch .cnt b{color:var(--text);font-weight:800}
.ch .tabs{margin-left:auto;margin-bottom:0}
.grid3{display:grid;grid-template-columns:repeat(3,1fr);gap:14px}
.ccard{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px;
  text-align:center;text-decoration:none;color:inherit;display:block;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.ccard:hover{border-color:#c7e2dc}
.ccard .av{width:66px;height:66px;border-radius:20px;margin:0 auto 12px;background:#dcf2ed;overflow:hidden;
  color:#237f72;display:grid;place-items:center;font-size:22px;font-weight:800}
.ccard .av img{width:100%;height:100%;object-fit:cover}
.ccard h4{margin:0 0 5px;font-size:16px}
.ccard .m{font-size:13px;color:var(--sub);margin-bottom:11px;line-height:1.6}
.ccard .m b{color:#c99a1f}
.ccard .tg{display:flex;flex-wrap:wrap;gap:5px;justify-content:center;margin-bottom:13px;min-height:26px}
.ccard .tg span{background:#f0f4f3;color:#6d7c79;border-radius:var(--r-pill);padding:4px 10px;font-size:12px}
.ccard .pay{font-size:15px;font-weight:800;color:var(--mint-dark)}
.ccard .pay small{font-size:12px;color:#9ba7a4;font-weight:400}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>돌보미 찾기</b></div>
    <h1><%= pageTxt.text("care.caregiverlist.head.title") %></h1>
    <p><%= pageTxt.text("care.caregiverlist.head.desc") %></p>
  </div>
</section>

<main>
  <form class="filter" method="get">
    <input type="hidden" name="sort" value="<%=sort%>">
    <h3><%= pageTxt.text("care.caregiverlist.filter.title") %></h3>
    <div class="fg">
      <h4>지역</h4>
      <select name="region">
        <option value="">부산 전체</option>
<% for (String r : regionOpt) { %>
        <option <%= r.equals(region) ? "selected" : "" %>><%=r%></option>
<% } %>
      </select>
    </div>
    <div class="fg">
      <h4>돌볼 대상</h4>
<% for (String[] t : targetOpt) { %>
      <label><input type="checkbox" name="target" value="<%=t[0]%>" <%= has(targets, t[0]) ? "checked" : "" %>> <%=t[1]%></label>
<% } %>
    </div>
    <div class="fg">
      <h4>가능한 일</h4>
<% for (String t : taskOpt) { %>
      <label><input type="checkbox" name="task" value="<%=t%>" <%= has(tasks, t) ? "checked" : "" %>> <%=t%></label>
<% } %>
    </div>
    <div class="fg">
      <h4>돌봄 경험 상황</h4>
      <select name="exp">
        <option value="">전체</option>
<% for (TagBean t : sitTags) { %>
        <option value="<%=h(t.getTagCode())%>" <%= t.getTagCode().equals(exp) ? "selected" : "" %>><%=h(t.getTagName())%></option>
<% } %>
      </select>
    </div>
    <div class="fg">
      <h4>요일</h4>
<% for (int d = 0; d < 7; d++) { %>
      <label><input type="checkbox" name="day" value="<%=d%>" <%= has(days, String.valueOf(d)) ? "checked" : "" %>> <%=dayName[d]%></label>
<% } %>
    </div>
    <button type="submit" class="btn btn-primary">이 조건으로 찾기</button>
  </form>

  <div class="cards">
    <div class="ch">
      <span class="cnt"><%= pageTxt.text("care.caregiverlist.count", total) %></span>
      <div class="tabs">
        <a class="<%= "rating".equals(sort) ? "on" : "" %>" href="?sort=rating<%=cond%>">평점 순</a>
        <a class="<%= "career".equals(sort) ? "on" : "" %>" href="?sort=career<%=cond%>">경력 순</a>
        <a class="<%= "pay".equals(sort) ? "on" : "" %>" href="?sort=pay<%=cond%>">금액 낮은 순</a>
      </div>
    </div>

<% if (list.size() == 0) { %>
    <div class="empty">
      <p><%= pageTxt.text("care.caregiverlist.empty.title") %></p>
      <span><%= pageTxt.text("care.caregiverlist.empty.desc") %></span>
    </div>
<% } else { %>
    <div class="grid3">
<%   for (CaregiverBean c : list) {
       MemberBean m = mgr.getMember(c.getMemberId());
       String nm = (m == null || m.getName() == null || m.getName().length() == 0) ? "돌보미" : m.getName();
       String first = nm.substring(0, 1);
       Vector<CaregiverOptionBean> rg = mgr.listOption(c.getMemberId(), "REGION");
       Vector<CaregiverOptionBean> tk = mgr.listOption(c.getMemberId(), "TASK");
       String photo = mgr.getPhotoSrc(request.getContextPath(), c.getMemberId());
       String regionTx = "";
       for (int i = 0; i < rg.size() && i < 2; i++) regionTx += (i > 0 ? ", " : "") + rg.get(i).getCodeValue();
       if (rg.size() > 2) regionTx += " 외 " + (rg.size() - 2);
%>
      <a class="ccard" href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=<%=h(c.getMemberId())%>">
        <div class="av">
<%       if (photo != null) { %>
          <img src="<%=photo%>" alt="">
<%       } else { %><%=h(first)%><% } %>
        </div>
        <h4><%=h(first)%>○○ <% if (m != null && "EXCELLENT".equals(m.getMatchGrade())) { %><span class="badge b-mint">우수</span><% } %></h4>
        <div class="m"><%= "M".equals(c.getGender()) ? "남성" : "여성" %> · <%=h(c.getAgeRange())%> · <%=h(regionTx)%><br>
          <b>★ <%= String.format("%.1f", c.getAvgRating()) %></b> · 후기 <%=c.getReviewCount()%> · 경력 <%= c.getCareerYear() > 0 ? c.getCareerYear() + "년" : "신규" %></div>
        <div class="tg">
<%       for (int i = 0; i < tk.size() && i < 3; i++) {
           CaregiverOptionBean o = tk.get(i);
           String tn = "기타".equals(o.getCodeValue()) && o.getEtcText() != null ? o.getEtcText() : o.getCodeValue(); %>
          <span><%=h(tn)%></span>
<%       } %>
        </div>
        <div class="pay"><% if (c.getPay() > 0) { %><%= String.format("%,d", c.getPay()) %>원 <small>/ 시간</small><% } else { %>협의<% } %></div>
      </a>
<%   } %>
    </div>

    <div class="pager">
<%   /* 페이지 번호는 1~10, 11~20 처럼 10개씩 묶어서 보여 준다. 이전·다음은 묶음 단위로 옮기고, 맨처음·맨끝은 첫·끝 페이지로 간다 */
     int from = ((nowPage - 1) / 10) * 10 + 1, to = Math.min(totalPage, from + 9);
     String pg = "?sort=" + sort + cond + "&nowPage=";
     if (nowPage > 1) { %><a href="<%=pg%>1">맨처음</a><% }
     if (from > 1) { %><a href="<%=pg%><%=from - 1%>">이전</a><% }
     for (int p = from; p <= to; p++) { %><a class="<%= p == nowPage ? "on" : "" %>" href="<%=pg%><%=p%>"><%=p%></a><% }
     if (to < totalPage) { %><a href="<%=pg%><%=to + 1%>">다음</a><% }
     if (nowPage < totalPage) { %><a href="<%=pg%><%=totalPage%>">맨끝</a><% } %>
    </div>
<% } %>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
