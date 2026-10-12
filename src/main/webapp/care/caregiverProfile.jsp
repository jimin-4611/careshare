<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 6 · 돌보미 프로필      담당 : 케어 ②
   기능 : CGV-02, STA-03, MAT-08
   테이블 : caregiver, caregiver_option, care_request(후기), job_post
   ── 이 화면이 "상세 틀"이다. 기관 상세(11), 게시글 상세(19), 매칭 상세(8)가
      같은 구조(좌 본문 + 우 액션 카드)를 쓴다.
   ════════════════════════════════════════════════════════════════ */

	request.setAttribute("menu",  "care");
	request.setAttribute("title", "돌보미 프로필");
	
	String cgvId  = request.getParameter("id");
	String reqNo  = request.getParameter("request_no");   // 추천 결과에서 들어온 경우
	
	if (cgvId == null || "".equals(cgvId)) {
	    response.sendRedirect(request.getContextPath() + "/care/home.jsp");
	    return;
	}
	
	String myId   = (String) session.getAttribute("idKey");
	String myType = (String) session.getAttribute("typeKey");

	CaregiverMgr mgr = new CaregiverMgr();
	CaregiverBean c = mgr.getCaregiver(cgvId);
	MemberBean m = mgr.getMember(cgvId);

	if (c == null || m == null) {
	    out.println("<script>alert('존재하지 않는 돌보미입니다.'); history.back();</script>");
	    return;
	}
	// 승인 전(대기·반려)인 프로필은 공개되지 않는다. 본인과 관리자만 볼 수 있다 (CGV-01)
	boolean self = cgvId.equals(myId);
	if (!"APPROVED".equals(c.getApproveStatus()) && !self && !"ADMIN".equals(myType)) {
	    out.println("<script>alert('공개되지 않은 프로필입니다.'); history.back();</script>");
	    return;
	}
	
	// 각 옵션 조회
	Vector<CaregiverOptionBean> targetList = mgr.listOption(cgvId, "TARGET");
	Vector<CaregiverOptionBean> taskList   = mgr.listOption(cgvId, "TASK");
	Vector<CaregiverOptionBean> regionList = mgr.listOption(cgvId, "REGION");
	Vector<CaregiverOptionBean> certList   = mgr.listOption(cgvId, "CERT");
	Vector<CaregiverOptionBean> expList    = mgr.listOption(cgvId, "EXP");
	Vector<CareRequestBean> reviews        = mgr.listReview(cgvId);
	JobPostBean job = mgr.getActiveJobPost(cgvId);
	
	// 매칭 확정 여부 확인 (top.jsp의 idKey 사용)
	boolean matched = false;
	if (myId != null) {
	    matched = mgr.isMatched(cgvId, myId);
	}

	// 경험 태그는 코드로 저장돼 있어 이름 사전이 필요하다
	java.util.Map<String, String> tagName = new java.util.HashMap<String, String>();
	for (TagBean tg : new TagMgr().listTag("SITUATION")) tagName.put(tg.getTagCode(), tg.getTagName());

	String photo = mgr.getPhotoSrc(request.getContextPath(), cgvId);

	// 문의는 로그인한 회원이 내 모집 중 요청서로 시작한다 (MAT-06). 돌보미도 보호자처럼 문의할 수 있고,
	// 자기 프로필에는 문의 버튼을 보이지 않는다
	// 승인되고 활동 중이며 정지·탈퇴·제한 등급이 아닌 돌보미에게만 문의할 수 있다 (chatStart.jsp · CaregiverMgr.isInquirable 와 같은 기준)
	boolean inquirable = mgr.isInquirable(cgvId);        // 판단은 한 곳(CaregiverMgr.isInquirable)에만 둔다
	boolean canAsk = myId != null && !cgvId.equals(myId) && inquirable;
	java.util.Vector<CareRequestBean> myReqs = new java.util.Vector<CareRequestBean>();
	if (canAsk) myReqs = new RequestMgr().listByMember(myId, "RECRUIT");
	
	// 추천 이유 조회
	String recReason = null;
	if (reqNo != null && !"".equals(reqNo)) {
	    try {
	        recReason = mgr.getRecommendReason(Integer.parseInt(reqNo), cgvId);
	    } catch(Exception ex) {}
	}
	
	// 이름 마스킹 처리: 매칭 확정이면 실명, 아니면 성+OO
	String displayName = m.getName();
	if (!matched && displayName != null && displayName.length() > 0) {
	    displayName = displayName.substring(0, 1) + "○○";
	}
%>
<% PageText pageTxt = new PageText("care/caregiverprofile", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
/* 상세 틀 — 좌 본문 + 우 액션 카드 */
main{width:1200px;margin:0 auto;padding:32px 0 80px;display:flex;gap:24px;align-items:flex-start}
.detail-col{flex:1;min-width:0}
.side-col{width:320px;flex-shrink:0;position:sticky;top:98px}
.profile-top{display:flex;gap:22px;align-items:flex-start;margin-bottom:22px}
.photo{width:108px;height:108px;border-radius:24px;flex:none;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:34px;font-weight:800}
.ptext{flex:1;min-width:0}
.ptext h1{margin:0 0 7px;font-size:26px;letter-spacing:-.04em}
.ptext .sub2{color:var(--sub);font-size:14px;margin-bottom:12px}
.metric{display:flex;gap:26px;padding:14px 0 0;border-top:1px solid var(--line)}
.metric div{font-size:13px;color:var(--sub)}
.metric b{display:block;font-size:19px;color:#263b37;font-weight:800;line-height:1.35}
.metric .star{color:#c99a1f}
.blk{margin-bottom:24px}
.blk h2{font-size:17px;margin:0 0 12px}
.dl{display:grid;grid-template-columns:118px 1fr;gap:9px 14px;font-size:14px}
.dl dt{color:var(--sub)}
.dl dd{margin:0}
.chips{display:flex;flex-wrap:wrap;gap:7px}
.chip{border:1px solid #dce9e5;background:#fff;color:#4b5b58;border-radius:var(--r-pill);
  padding:7px 14px;font-size:13px}
.chip.on{background:var(--mint-soft);border-color:#9ed9cf;color:var(--mint-dark);font-weight:700}
.chip small{color:#8a9694;margin-left:5px}
.review{border-top:1px solid #eef3f1;padding:15px 0}
.review:first-of-type{border-top:0;padding-top:0}
.review .rh{display:flex;align-items:center;gap:9px;margin-bottom:6px}
.review .rh b{font-size:14px}
.review .rh .star{color:#c99a1f;font-size:13px;font-weight:700}
.review .rh span{margin-left:auto;font-size:12px;color:#9ba7a4}
.review p{margin:0;font-size:14px;color:#44544f;line-height:1.7}
.why{background:var(--mint-soft);border-radius:var(--r-sm);padding:13px 15px;font-size:13px;
  color:#2c7d70;line-height:1.6;margin-bottom:16px}
.why b{display:block;margin-bottom:4px}
.hide-note{font-size:12px;color:#9ba7a4;line-height:1.6;margin-top:10px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>돌보미 프로필</b></div>
    <h1><%= pageTxt.text("care.caregiverprofile.head.title") %></h1>
    <p><%= pageTxt.text("care.caregiverprofile.head.desc") %></p>
  </div>
</section>

<%
  String askErr = request.getParameter("err");
  String askMsg = null;
  if ("ask1".equals(askErr)) askMsg = "모집 중인 내 요청서로만 문의할 수 있습니다.";
  else if ("ask2".equals(askErr)) askMsg = "이 요청서로 진행 중인 문의가 한도(일반 5개, 신뢰 등급이 주의이면 3개)에 찼습니다. 다른 문의를 정리한 뒤에 시도해 주세요.";
  else if ("ask3".equals(askErr)) askMsg = "문의를 시작하지 못했습니다. 잠시 뒤 다시 시도해 주세요.";
  else if ("ask4".equals(askErr)) askMsg = "지금은 문의를 받을 수 없는 돌보미입니다.";
  else if ("textcontact".equals(askErr)) askMsg = "매칭 확정 전에는 연락처나 개인 연락 수단을 보낼 수 없습니다. 처음 남길 말에서 빼고 다시 문의해 주세요.";
  else if ("textlong".equals(askErr)) askMsg = "처음 남길 말이 너무 깁니다. 500자 안으로 줄여 주세요.";
  else if ("textmarker".equals(askErr)) askMsg = "\"[제안]\" 이나 \"[돌봄 요청]\" 으로 시작하는 말은 보낼 수 없습니다.";
  if (askMsg != null) {
%>
<div style="width:1200px;margin:20px auto 0">
  <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger);margin-bottom:0"><%= askMsg %></div>
</div>
<% } %>
<main>
  <div class="detail-col">

    <%-- 이름은 성만 표시한다. 매칭이 확정된 보호자에게만 실명과 연락처를 보여 준다 --%>
    <div class="profile-top">
      <div class="photo" style="overflow:hidden">
<% if (photo != null) { %>
        <img src="<%=photo%>" alt="" style="width:100%;height:100%;object-fit:cover">
<% } else { %><%= h(m.getName() == null || m.getName().length() == 0 ? "돌" : m.getName().substring(0, 1)) %><% } %>
      </div>
      <div class="ptext">
        <h1><%= h(displayName) %> 돌보미 
        <% if ("EXCELLENT".equals(m.getMatchGrade())) { %>
        	<span class="badge b-mint">우수</span>
        <% } %>
        </h1>
        <div class="sub2">
        	<%= "M".equals(c.getGender()) ? "남성" : "여성" %> · <%= h(c.getAgeRange()) %> · 
			<% for (int i = 0; i < regionList.size(); i++) { %>
			  <%= h(regionList.get(i).getCodeValue()) %><%= (i < regionList.size() - 1) ? ", " : "" %>
			<% } %>
<% if (matched && m.getPhone() != null) { %>
          <br>연락처 <b><%= h(m.getPhone()) %></b>
<% } %>
<% if (!"APPROVED".equals(c.getApproveStatus())) { %>
          <br><span class="badge b-yellow"><%= "PENDING".equals(c.getApproveStatus()) ? "승인 대기 · 나만 볼 수 있음" : "반려됨 · 나만 볼 수 있음" %></span>
<% } %>
        </div>
        <div class="metric">
          <div><b class="star"><%= String.format("%.1f", c.getAvgRating()) %></b>평균 평점</div>
          <div><b><%= c.getReviewCount() %></b>후기</div>
          <div><b><%= c.getMatchDoneCount() %></b>매칭 완료</div>
          <div><b><%= c.getResponseRate() %>%</b>응답률</div>
          <div><b><%= c.getAnswerPickCount() %></b>댓글 채택</div>
        </div>
      </div>
    </div>

<!-- 2. 돌봄 가능 조건 -->
    <div class="blk">
      <h2><%= pageTxt.text("care.caregiverprofile.cond.title") %></h2>
      <dl class="dl">
        <dt>돌볼 수 있는 대상</dt>
        <dd class="chips">
          <% 
            for (CaregiverOptionBean opt : targetList) {
              String val = opt.getCodeValue();
              String tName = "SENIOR".equals(val) ? "어르신" : "DISABLED".equals(val) ? "장애가 있는 가족"
                           : "INFANT".equals(val) ? "아이" : ("ETC".equals(val) ? (opt.getEtcText() != null ? opt.getEtcText() : "기타") : val);
          %>
            <span class="chip"><%= h(tName) %></span>
          <% } %>
        </dd>
        <dt>가능한 업무</dt>
        <dd class="chips">
          <% for (CaregiverOptionBean opt : taskList) { %>
            <span class="chip"><%= h("기타".equals(opt.getCodeValue()) && opt.getEtcText() != null ? opt.getEtcText() : opt.getCodeValue()) %></span>
          <% } %>
        </dd>
        <dt>가능 요일</dt>
        <dd>
          <%
            String[] DAY_KOR = { "월", "화", "수", "목", "금", "토", "일" };
            StringBuilder sbDay = new StringBuilder();
            String dBit = c.getDayBit();
            if (dBit != null) {
              for (int d = 0; d < dBit.length() && d < 7; d++) {
                if (dBit.charAt(d) == '1') {
                  if (sbDay.length() > 0) sbDay.append(" · ");
                  sbDay.append(DAY_KOR[d]);
                }
              }
            }
          %>
          <%= sbDay.length() == 0 ? "협의 필요" : sbDay.toString() %>
        
        </dd>
        <dt>가능 시각</dt>
        <dd>
          <%= (c.getStartTime() != null && c.getStartTime().length() >= 5) ? c.getStartTime().substring(0, 5) : "" %> ~ 
          <%= (c.getEndTime() != null && c.getEndTime().length() >= 5) ? c.getEndTime().substring(0, 5) : "" %>
        </dd>
        <dt>시간당 희망 금액</dt>
        <dd>
          <b><%= c.getPay() > 0 ? String.format("%,d", c.getPay()) + "원" : "금액 협의" %></b>
          <% if ("Y".equals(c.getPayNego())) { %><span style="color:#9ba7a4">협의 가능</span><% } %>
        </dd>
      </dl>
    </div>

    <!-- 3. 돌봄 경험 (EXP) -->
    <div class="blk">
      <h2><%= pageTxt.text("care.caregiverprofile.exp.title") %></h2>
      <p style="font-size:13px;color:var(--sub);margin-bottom:10px">
        <%= pageTxt.text("care.caregiverprofile.exp.desc") %></p>
      <div class="chips">
        <% if (expList.size() == 0) { %>
          <span style="font-size:13px;color:#9ba7a4"><%= pageTxt.text("care.caregiverprofile.exp.none") %></span>
        <% } else {
             for (CaregiverOptionBean opt : expList) {
               boolean hasCount = opt.getExpCount() > 0;
               // EXP 는 tag_code 만 저장되므로 태그 이름 사전으로 바꿔 보여 준다
               String expName = tagName.get(opt.getTagCode()) != null ? tagName.get(opt.getTagCode()) : opt.getTagCode();
        %>
          <span class="chip <%= hasCount ? "on" : "" %>">
            <%= h(expName) %>
            <% if (hasCount) { %><small><%= opt.getExpCount() %>회</small><% } %>
          </span>
        <%   }
           } %>
      </div>
    </div>

    <!-- 자격과 경력 -->
    <div class="blk">
      <h2><%= pageTxt.text("care.caregiverprofile.cert.title") %></h2>
      <dl class="dl">
        <dt>보유 자격</dt>
        <dd class="chips">
          <% if (certList.size() == 0) { %>
            <span style="font-size:13px;color:#9ba7a4"><%= pageTxt.text("care.caregiverprofile.cert.none") %></span>
          <% } else {
               for (CaregiverOptionBean opt : certList) {
                 String cv = opt.getCodeValue();
                 String cName = "CARE".equals(cv) ? "요양보호사" : "NURSE".equals(cv) ? "간호조무사"
                              : "SOCIAL".equals(cv) ? "사회복지사" : "DEMENTIA".equals(cv) ? "치매전문교육 이수"
                              : ("ETC".equals(cv) && opt.getEtcText() != null ? opt.getEtcText() : "그 밖");
          %>
            <span class="chip"><%= h(cName) %></span>
          <%   }
             } %>
        </dd>
        <dt>돌봄 경력</dt>
        <dd><%= c.getCareerYear() > 0 ? c.getCareerYear() + "년" : "신규" %></dd>
        <dt>주요 경력</dt>
        <dd><%= (c.getCareerText() != null && !"".equals(c.getCareerText())) ? h(c.getCareerText()) : pageTxt.text("care.caregiverprofile.career.none") %></dd>
      </dl>
      <p class="hide-note"><%= pageTxt.text("care.caregiverprofile.cert.note") %></p>
    </div>

    <!-- 자기소개 -->
    <div class="blk">
      <h2><%= pageTxt.text("care.caregiverprofile.intro.title") %></h2>
      <p style="font-size:14px;line-height:1.8;color:#44544f;margin:0;white-space:pre-line">
        <%= (c.getIntro() != null && !"".equals(c.getIntro())) ? h(c.getIntro()) : pageTxt.text("care.caregiverprofile.intro.none") %>
      </p>
    </div>

    <!-- 4. 돌보미 후기 (reviews) -->
    <div class="blk">
      <h2><%= pageTxt.text("care.caregiverprofile.review.title") %> <span style="font-weight:400;color:#9ba7a4;font-size:14px"><%= reviews.size() %></span></h2>
      <% if (reviews.size() == 0) { %>
        <p style="font-size:14px;color:#9ba7a4;margin:16px 0"><%= pageTxt.text("care.caregiverprofile.review.none") %></p>
      <% } else {
           for (CareRequestBean r : reviews) {
             int starCount = r.getRating();
             StringBuilder stars = new StringBuilder();
             for (int s = 1; s <= 5; s++) {
               stars.append(s <= starCount ? "★" : "☆");
             }
             /* 보호자 이름은 첫 글자만 보인다. 탈퇴한 회원은 이름 대신 "탈퇴한 회원" (MEM-07) */
             String rWriter;
             if ("WITHDRAWN".equals(r.getWriterStatus())) {
               rWriter = "탈퇴한 회원";
             } else {
               String wn = r.getWriterName();
               rWriter = (wn == null || wn.length() == 0) ? "보호자" : "보호자 " + wn.substring(0, 1) + "○○";
             }
             String rDate = r.getReviewDate() != null && r.getReviewDate().length() >= 10 ? r.getReviewDate().substring(0, 10) : "";
      %>
        <div class="review">
          <div class="rh">
            <b><%= h(rWriter) %></b>
            <span class="star"><%= stars.toString() %></span>
            <span><%= rDate %></span>
          </div>
          <p><%= r.getReview() == null ? "" : h(r.getReview()) %></p>
        </div>
      <%   }
         } %>
    </div>
  </div>

  <!-- 5. 우측 액션 사이드바 -->
  <div class="side-col">
    <!-- 추천 이유: request_no가 넘어왔고 추천 사유가 있을 때만 노출 -->
    <% if (recReason != null && !"".equals(recReason)) { %>
    <div class="why">
      <b><%= pageTxt.text("care.caregiverprofile.why.title") %></b>
      <%= h(recReason) %>
    </div>
    <% } %>

    <div class="act-card">
      <h3><%= pageTxt.text("care.caregiverprofile.act.title") %></h3>
<% if (canAsk && myReqs.size() > 0) { %>
      <form method="post" action="<%=request.getContextPath()%>/care/chatStart.jsp">
        <input type="hidden" name="id" value="<%=h(cgvId)%>">
        <select name="request_no" style="margin-bottom:10px">
<%   for (CareRequestBean rq : myReqs) {
       String rt = "SENIOR".equals(rq.getTargetType()) ? "어르신" : "DISABLED".equals(rq.getTargetType()) ? "장애가 있는 가족"
                 : "INFANT".equals(rq.getTargetType()) ? "아이" : "돌봄";
       boolean pick = (reqNo != null && reqNo.equals(String.valueOf(rq.getRequestNo()))); %>
          <option value="<%=rq.getRequestNo()%>" <%= pick ? "selected" : "" %>><%=rt%> · <%=h(rq.getGu())%> · <%=rq.getStartDate()%> 부터</option>
<%   } %>
        </select>
        <textarea name="content" rows="3" maxlength="500" placeholder="처음 남길 말이 있으면 적어 주세요 (선택)" style="width:100%;margin-bottom:10px"></textarea>
        <button type="submit" class="btn btn-primary">문의하기</button>
      </form>
<% } else if (canAsk) { %>
      <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서 쓰고 문의하기</a>
      <p class="hide-note"><%= pageTxt.text("care.caregiverprofile.act.noreq") %></p>
<% } else if (myId == null) { %>
      <%-- 로그인한 뒤 이 프로필로 돌아온다 (MEM-04) --%>
      <a class="btn btn-primary" href="<%=request.getContextPath()%>/member/login.jsp?url=<%=URLEncoder.encode("/care/caregiverProfile.jsp?id=" + cgvId + ((reqNo != null && reqNo.matches("[0-9]+")) ? "&request_no=" + reqNo : ""), "UTF-8")%>">로그인하고 문의하기</a>
<% } else if (self) { %>
      <p class="hide-note" style="margin-top:0"><%= pageTxt.text("care.caregiverprofile.act.self") %></p>
<% } else if (!inquirable) { %>
      <p class="hide-note" style="margin-top:0"><%= pageTxt.text("care.caregiverprofile.act.closed") %></p>
<% } %>
<% if (canAsk && job != null) { %>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/requestSend.jsp?id=<%=h(cgvId)%>">돌봄 요청 보내기</a>
<% } %>
      <p class="hide-note">
        <%= pageTxt.text("care.caregiverprofile.act.note") %>
      </p>
    </div>

    <!-- 현재 구직 공고: OPEN 상태인 공고가 있을 때 노출 -->
    <% if (job != null) { %>
    <div class="act-card">
      <h3><%= pageTxt.text("care.caregiverprofile.job.title") %></h3>
      <dl class="dl" style="grid-template-columns:76px 1fr;font-size:13px">
        <dt>가능 기간</dt>
        <dd><%= job.getStartDate() %> ~ <%= job.getEndDate() %></dd>
        <dt>형태</dt>
        <dd><%= "ONEDAY".equals(job.getCareType()) ? "하루" : "REGULAR".equals(job.getCareType()) ? "정기" : h(job.getCareTypeEtc() == null || "".equals(job.getCareTypeEtc()) ? "기타" : job.getCareTypeEtc()) %></dd>
        <dt>희망 금액</dt>
        <dd><%= job.getPay() > 0 ? "시간당 " + String.format("%,d", job.getPay()) + "원" : "협의" %></dd>
      </dl>
      <p style="font-size:13px;color:#44544f;margin:12px 0 0;line-height:1.7;white-space:pre-line">
        <%= job.getIntro() == null ? "" : h(job.getIntro()) %>
      </p>
    </div>
    <% } %>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
