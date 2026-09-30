<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.MemberBean" %>
<%@ include file="/inc/top.jsp" %>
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
	
	/* TODO (케어 ②)
	   CaregiverMgr mgr = new CaregiverMgr();
	   CaregiverBean c   = mgr.getCaregiver(cgvId);
	   Vector<String> targets = mgr.listOption(cgvId, "TARGET");
	   Vector<String> tasks   = mgr.listOption(cgvId, "TASK");
	   Vector<String> regions = mgr.listOption(cgvId, "REGION");
	   Vector<String> exps    = mgr.listOption(cgvId, "EXP");     // 경험 태그 + 횟수
	   Vector<CareRequestBean> reviews = mgr.listReview(cgvId);   // 완료 매칭의 후기
	
	   // 매칭이 확정된 보호자에게만 실명·연락처를 보여준다 (3.9 정보 공개 원칙)
	   boolean matched = mgr.isMatched(idKey, cgvId);
	*/
	
	if (cgvId == null || "".equals(cgvId)) {
	    response.sendRedirect(request.getContextPath() + "/care/home.jsp");
	    return;
	}
	
	CaregiverMgr mgr = new CaregiverMgr();
	CaregiverBean c = mgr.getCaregiver(cgvId);
	MemberBean m = mgr.getMember(cgvId);
	
	if (c == null || m == null) {
	    out.println("<script>alert('존재하지 않는 돌보미입니다.'); history.back();</script>");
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
	if (login) {
	    matched = mgr.isMatched(cgvId, idKey);
	}
	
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
    <h1>돌보미 프로필</h1>
    <p>매칭이 확정되기 전에는 실명과 연락처가 공개되지 않습니다.</p>
  </div>
</section>

<main>
  <div class="detail-col">

    <%-- TODO : c.getName() 의 성만 표시. 확정 후에는 실명 --%>
    <div class="profile-top">
      <div class="photo">김이미지기능 넣어야함</div>
      <div class="ptext">
        <h1><%= displayName %> 돌보미 
        <% if ("EXCELLENT".equals(m.getMatchGrade())) { %>
        	<span class="badge b-mint">우수</span>
        <% } %>
        </h1>
        <div class="sub2">
        	<%= "M".equals(c.getGender()) ? "남성" : "여성" %> · <%= c.getAgeRange() %> · 
			<% for (int i = 0; i < regionList.size(); i++) { %>
			  <%= regionList.get(i).getCodeValue() %><%= (i < regionList.size() - 1) ? ", " : "" %>
			<% } %>
        </div>
        <div class="metric">
          <div><b class="star"><%= String.format("%.1f", c.getAvgRating()) %></b>평균 평점</div>
          <div><b><%= c.getReviewCount() %></b>후기</div>
          <div><b><%= c.getMatchDoneCount() %></b>매칭 완료</div>
          <div><b><%= c.getResponseRate() %>%</b>응답률</div>
          <div><b><%= c.getAnswerPickCount() %></b>답변 채택</div>
        </div>
      </div>
    </div>

<!-- 2. 돌봄 가능 조건 -->
    <div class="blk">
      <h2>돌봄 가능 조건</h2>
      <dl class="dl">
        <dt>돌볼 수 있는 대상</dt>
        <dd class="chips">
          <% 
            for (CaregiverOptionBean opt : targetList) {
              String val = opt.getCodeValue();
              String tName = "SENIOR".equals(val) ? "어르신" : "DISABLED".equals(val) ? "장애가 있는 가족"
                           : "INFANT".equals(val) ? "아이" : ("ETC".equals(val) ? (opt.getEtcText() != null ? opt.getEtcText() : "기타") : val);
          %>
            <span class="chip"><%= tName %></span>
          <% } %>
        </dd>
        <dt>가능한 업무</dt>
        <dd class="chips">
          <% for (CaregiverOptionBean opt : taskList) { %>
            <span class="chip"><%= opt.getCodeValue() %></span>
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
          <% if (dBit != null && !"".equals(dBit)) { %><span style="color:#9ba7a4">(<%= dBit %>)</span><% } %>
        </dd>
        <dt>가능 시각</dt>
        <dd>
          <%= (c.getStartTime() != null && c.getStartTime().length() >= 5) ? c.getStartTime().substring(0, 5) : "" %> ~ 
          <%= (c.getEndTime() != null && c.getEndTime().length() >= 5) ? c.getEndTime().substring(0, 5) : "" %>
        </dd>
        <dt>시간당 희망 금액</dt>
        <dd>
          <b><%= String.format("%,d", c.getPay()) %>원</b>
          <% if ("Y".equals(c.getPayNego())) { %><span style="color:#9ba7a4">협의 가능</span><% } %>
        </dd>
      </dl>
    </div>

    <!-- 3. 돌봄 경험 (EXP) -->
    <div class="blk">
      <h2>돌봄 경험</h2>
      <p style="font-size:13px;color:var(--sub);margin-bottom:10px">
        본인이 등록한 것과 매칭이 완료될 때마다 자동으로 쌓인 것이 함께 표시됩니다.</p>
      <div class="chips">
        <% if (expList.size() == 0) { %>
          <span style="font-size:13px;color:#9ba7a4">등록된 경험 태그가 없습니다.</span>
        <% } else {
             for (CaregiverOptionBean opt : expList) {
               boolean hasCount = opt.getExpCount() > 0;
               // 태그명이 codeValue 혹은 tagCode에 담겨 전달됨
               String expName = opt.getCodeValue() != null ? opt.getCodeValue() : opt.getTagCode();
        %>
          <span class="chip <%= hasCount ? "on" : "" %>">
            <%= expName %>
            <% if (hasCount) { %><small><%= opt.getExpCount() %>회</small><% } %>
          </span>
        <%   }
           } %>
      </div>
    </div>

    <!-- 자격과 경력 -->
    <div class="blk">
      <h2>자격과 경력</h2>
      <dl class="dl">
        <dt>보유 자격</dt>
        <dd class="chips">
          <% if (certList.size() == 0) { %>
            <span style="font-size:13px;color:#9ba7a4">보유 자격 없음</span>
          <% } else {
               for (CaregiverOptionBean opt : certList) {
                 String cv = opt.getCodeValue();
                 String cName = "CARE".equals(cv) ? "요양보호사" : "NURSE".equals(cv) ? "간호조무사"
                              : "SOCIAL".equals(cv) ? "사회복지사" : "DEMENTIA".equals(cv) ? "치매전문교육 이수" : cv;
          %>
            <span class="chip"><%= cName %></span>
          <%   }
             } %>
        </dd>
        <dt>돌봄 경력</dt>
        <dd><%= c.getCareerYear() > 0 ? c.getCareerYear() + "년" : "신규" %></dd>
        <dt>주요 경력</dt>
        <dd><%= (c.getCareerText() != null && !"".equals(c.getCareerText())) ? c.getCareerText() : "기재된 경력 사항이 없습니다." %></dd>
      </dl>
      <p class="hide-note">자격증 사본은 관리자만 확인할 수 있습니다.</p>
    </div>

    <!-- 자기소개 -->
    <div class="blk">
      <h2>자기소개</h2>
      <p style="font-size:14px;line-height:1.8;color:#44544f;margin:0;white-space:pre-line">
        <%= (c.getIntro() != null && !"".equals(c.getIntro())) ? c.getIntro() : "등록된 자기소개가 없습니다." %>
      </p>
    </div>

    <!-- 4. 돌보미 후기 (reviews) -->
    <div class="blk">
      <h2>돌보미 후기 <span style="font-weight:400;color:#9ba7a4;font-size:14px"><%= reviews.size() %></span></h2>
      <% if (reviews.size() == 0) { %>
        <p style="font-size:14px;color:#9ba7a4;margin:16px 0">아직 등록된 돌봄 후기가 없습니다.</p>
      <% } else {
           for (CareRequestBean r : reviews) {
             int starCount = r.getRating();
             StringBuilder stars = new StringBuilder();
             for (int s = 1; s <= 5; s++) {
               stars.append(s <= starCount ? "★" : "☆");
             }
             String rWriter = r.getMemberId();
             if (rWriter != null && rWriter.length() > 1) {
               rWriter = rWriter.substring(0, 1) + "○○";
             }
             String rDate = r.getReviewDate() != null && r.getReviewDate().length() >= 10 ? r.getReviewDate().substring(0, 10) : "";
      %>
        <div class="review">
          <div class="rh">
            <b>보호자 <%= rWriter %></b>
            <span class="star"><%= stars.toString() %></span>
            <span><%= rDate %></span>
          </div>
          <p><%= r.getReview() == null ? "" : r.getReview() %></p>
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
      <b>이 돌보미를 추천한 이유</b>
      <%= recReason %>
    </div>
    <% } %>

    <div class="act-card">
      <h3>연락하기</h3>
      <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/chat.jsp?id=<%=cgvId%><%= (reqNo != null && !"".equals(reqNo)) ? "&request_no=" + reqNo : "" %>">문의하기</a>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/requestSend.jsp?id=<%=cgvId%>">돌봄 요청 보내기</a>
      <p class="hide-note">
        매칭이 확정되면 실명, 연락처, 상세 주소가 서로에게 공개됩니다.<br>
        같은 요청서에서 동시에 문의할 수 있는 돌보미는 최대 5명입니다.
      </p>
    </div>

    <!-- 현재 구직 공고: OPEN 상태인 공고가 있을 때 노출 -->
    <% if (job != null) { %>
    <div class="act-card">
      <h3>현재 구직 공고</h3>
      <dl class="dl" style="grid-template-columns:76px 1fr;font-size:13px">
        <dt>가능 기간</dt>
        <dd><%= job.getStartDate() %> ~ <%= job.getEndDate() %></dd>
        <dt>형태</dt>
        <dd><%= "ONEDAY".equals(job.getCareType()) ? "하루" : "정기" %></dd>
        <dt>희망 금액</dt>
        <dd>시간당 <%= String.format("%,d", job.getPay()) %>원</dd>
      </dl>
      <p style="font-size:13px;color:#44544f;margin:12px 0 0;line-height:1.7;white-space:pre-line">
        <%= job.getIntro() == null ? "" : job.getIntro() %>
      </p>
    </div>
    <% } %>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
