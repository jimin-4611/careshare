<%@ page contentType="text/html; charset=UTF-8" isELIgnored="true" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%!
/* 자바 문자열을 자바스크립트 '...' 안에 넣을 수 있게 바꾼다.
   상황 설명에 따옴표나 줄바꿈이 있으면 스크립트가 깨지기 때문이다. */
String js(String s) {
	if (s == null) return "";
	return s.replace("\\", "\\\\").replace("'", "\\'")
	        .replace("\r", "").replace("\n", "\\n").replace("<", "\\x3c");
}
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 4-1 · 돌봄 요청서 작성      담당 : 케어 ① (팀장)
   기능 : MAT-01 ~ MAT-03, MAT-14
   테이블 : care_request, request_option, tag

   ★ isELIgnored="true" 를 지우지 않는다.
     아래 스크립트는 `${a}` 모양의 자바스크립트 문자열을 쓴다. 톰캣은 이것을
     JSP 의 EL 로 먼저 읽어 빈 글자로 바꿔 버린다. 그러면 연령대·필요한 도움
     목록이 비고, ${Number(...)} 에서는 오류가 나서 화면이 중간에 끊긴다.

   ★ request_no 가 넘어오면 고치기(MAT-03)다. 저장된 값을 미리 채워 둔다.
   ════════════════════════════════════════════════════════════════ */

if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url=/care/requestForm.jsp");
	return;
}

/* 상황 태그와 자동 제안용 단어는 관리자가 등록해 둔 것을 읽어 온다 (sql/tag.sql).
   자바에 박아 두면 관리자가 태그를 고쳐도 화면이 따라가지 못한다. */
TagMgr tagMgr = new TagMgr();
Vector<TagBean> tagList = tagMgr.listTag("SITUATION");

/* 보호자의 구를 미리 골라 두면 대부분 그대로 쓴다 */
MemberMgr  mMgr = new MemberMgr();
MemberBean me   = mMgr.getMember((String) session.getAttribute("idKey"));
String myGu = (me == null || me.getGu() == null) ? "" : me.getGu();

/* 마이페이지의 돌봄 프로필에 적어 둔 대상을 기본으로 골라 둔다 (MEM-06).
   여러 분을 돌보는 사람은 대상을 여러 개 골라 두었을 수 있는데, 요청서는 한 분씩
   내는 것이므로 첫 번째만 쓴다. 다른 대상이면 화면에서 눌러 바꾸면 된다. */
String myTarget    = "";
String myTargetEtc = "";
Vector<MemberOptionBean> myTargets =
        mMgr.getOption((String) session.getAttribute("idKey"), "TARGET");
if (myTargets.size() > 0) {
	myTarget    = myTargets.get(0).getCodeValue() == null ? "" : myTargets.get(0).getCodeValue();
	myTargetEtc = myTargets.get(0).getEtcText()   == null ? "" : myTargets.get(0).getEtcText();
}
/* 화면의 data-value 는 사람이 읽는 말이라 코드에서 되돌려 준다 */
String myTargetName = "SENIOR".equals(myTarget)   ? "어르신"
                    : "DISABLED".equals(myTarget) ? "장애 가족"
                    : "INFANT".equals(myTarget)   ? "영유아·아동"
                    : "ETC".equals(myTarget)      ? "기타" : "";

/* ── 고치기 ── 본인의 모집 중 요청서만 고칠 수 있다 */
RequestMgr      rMgr    = new RequestMgr();
CareRequestBean edit    = null;
Vector<String>  editHelp = new Vector<String>();
Vector<String>  editTag  = new Vector<String>();
String editNo = request.getParameter("request_no");
if (editNo != null && !"".equals(editNo)) {
	try { edit = rMgr.getRequest(Integer.parseInt(editNo)); } catch (Exception e2) {}
	if (edit == null || !edit.getMemberId().equals(session.getAttribute("idKey"))
	    || !"RECRUIT".equals(edit.getStatus())) {
		response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=request&msg=e0");
		return;
	}
	editHelp = rMgr.getOption(edit.getRequestNo(), "HELP");
	editTag  = rMgr.getOption(edit.getRequestNo(), "SITUATION");
	if (edit.getGu() != null) myGu = edit.getGu();
}

/* ── 저장하다 막혀서 돌아온 경우 (10월 6일 추가) ──
   requestProc 가 값 검사에서 막히면 적은 값을 담아 이 화면으로 forward 한다.
   그때는 DB 의 값이 아니라 방금 적은 값으로 칸을 다시 채운다 (아래 fillEdit). */
CareRequestBean back = (CareRequestBean) request.getAttribute("backBean");
String backErr = (String) request.getAttribute("backErr");
CareRequestBean fill = (back != null) ? back : edit;      // 칸을 채울 값. 둘 다 없으면 새 요청서
String fillHelpEtc = "";
if (back != null) {
	editHelp    = (Vector<String>) request.getAttribute("backHelp");
	editTag     = (Vector<String>) request.getAttribute("backTag");
	fillHelpEtc = (String) request.getAttribute("backHelpEtc");
	if (back.getGu() != null && !"".equals(back.getGu())) myGu = back.getGu();
} else if (edit != null) {
	fillHelpEtc = rMgr.getHelpEtc(edit.getRequestNo());
}

/* 매칭 신뢰 등급이 제한(LIMITED)이면 새 요청서를 쓸 수 없다 (TRS-04, 기능 설계서 5.3).
   고치기는 막지 않는다. 이미 낸 요청서를 고치는 것은 새로 쓰는 것이 아니다 */
if (edit == null && me != null && "LIMITED".equals(me.getMatchGrade())) {
	out.println("<script>alert('매칭 신뢰 등급이 제한이라 지금은 요청서를 쓰실 수 없습니다. 마이페이지의 신뢰 등급에서 이유를 확인해 주세요.');"
	          + "location.replace('" + request.getContextPath() + "/mypage/index.jsp?tab=trust');</script>");
	return;
}

request.setAttribute("menu",  "care");
request.setAttribute("title", edit == null ? "돌봄 요청서 작성" : "돌봄 요청서 고치기");
%>
<%@ include file="/inc/top.jsp" %>

<style>
/* 이 화면 전용 — 공통 규칙은 careshare.css 에 있다 */
body.as-caregiver nav a.for-caregiver{display:inline-block}
main{width:1200px;margin:0 auto;padding:36px 0 90px;display:flex;gap:24px;align-items:flex-start}
.form-col{flex:1;min-width:0}
.side-col{width:320px;flex-shrink:0;position:sticky;top:98px}
.steps{display:flex;gap:8px;margin-bottom:26px}
.step{flex:1;height:5px;border-radius:4px;background:#e2ece9}
.step.done{background:var(--mint)}
.slot-grid{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}
.slot{
    border:1px solid #dce9e5;border-radius:13px;padding:13px 10px;text-align:center;cursor:pointer;background:#fff;transition:.12s;
  }
.slot b{display:block;font-size:13px;margin-bottom:4px}
.slot span{font-size:11px;color:#94a19d}
.slot.selected{background:var(--mint-soft);border-color:var(--mint);}
.slot.selected b{color:var(--mint-dark)}
.amount-row{display:flex;gap:10px;align-items:center}
.amount-row .text-input{flex:1}
.amount-unit{font-size:13px;color:#8a9694;white-space:nowrap}
.suggest-box{margin-top:14px;border:1px dashed #bfe4dc;background:var(--mint-soft);border-radius:13px;padding:16px 18px}
.suggest-box .sb-title{font-size:12px;font-weight:800;color:var(--mint-dark);display:flex;align-items:center;gap:6px;margin-bottom:10px}
.suggest-box .sb-empty{font-size:12px;color:#8fa49e}
.tag-suggest-list{display:flex;flex-wrap:wrap;gap:8px}
.tag-pill{
    display:inline-flex;align-items:center;gap:6px;background:#fff;border:1px solid #b9e4da;
    color:var(--mint-dark);border-radius:20px;padding:7px 8px 7px 13px;font-size:12px;cursor:pointer;font-weight:600;
  }
.tag-pill.added{background:var(--mint-dark);border-color:var(--mint-dark);color:#fff}
.tag-pill .plus{font-size:14px;font-weight:800}
.confirmed-tags{display:flex;flex-wrap:wrap;gap:8px;margin-top:14px}
.confirmed-tags .empty{font-size:12px;color:#a3aead}
.ctag{
    display:inline-flex;align-items:center;gap:7px;background:#263b37;color:#fff;border-radius:20px;
    padding:7px 8px 7px 14px;font-size:12px;font-weight:700;
  }
.ctag button{background:none;border:0;color:#c7d6d2;font-size:14px;cursor:pointer;line-height:1;padding:0 2px}
.side-card{background:#fff;border:1px solid var(--line);border-radius:18px;padding:22px;margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.side-card h3{margin:0 0 14px;font-size:14px}
.flow-item{display:flex;gap:10px;padding:8px 0}
.flow-dot{width:22px;height:22px;border-radius:50%;background:var(--mint-soft);color:var(--mint-dark);font-size:11px;font-weight:800;display:grid;place-items:center;flex-shrink:0}
.flow-item.on .flow-dot{background:var(--mint);color:#fff}
.flow-item b{display:block;font-size:12.5px}
.flow-item small{display:block;color:#94a19d;font-size:11px;margin-top:2px}
.flow-line{width:1px;background:#e2ece9;margin-left:10.5px}
.summary-row{display:flex;justify-content:space-between;font-size:12px;padding:8px 0;border-bottom:1px solid #f0f4f3}
.summary-row:last-child{border-bottom:0}
.summary-row span:first-child{color:#8a9694}
.summary-row span:last-child{font-weight:700;text-align:right;max-width:170px}
@media(max-width:1220px){
    .header-inner,main,.page-head-inner,.footer-inner{width:1100px}
</style>

<%
/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 7일 수정, 돌봄 찾기 홈과 같은 방식).
     관리자로 들어오면 오른쪽 아래 "문구 고치기" 로 화면에서 바로 고친다 (inc/bottom.jsp).
     입력칸 이름·버튼·선택지·검사 메시지는 화면 동작이라 코드에 둔다. */
PageText pageTxt = new PageText("care/requestform", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b><%= pageTxt.text(edit == null ? "care.requestform.head.title" : "care.requestform.head.title.edit") %></b></div>
    <h1><%= pageTxt.text(edit == null ? "care.requestform.head.title" : "care.requestform.head.title.edit") %></h1>
<% if (edit == null) { %>
    <p><%= pageTxt.text("care.requestform.head.desc") %></p>
<% } else { %>
    <p><%= pageTxt.text("care.requestform.head.desc.edit") %></p>
<% } %>
  </div>
</section>

<main>
  <%-- novalidate : 브라우저 기본 말풍선을 끄고, 아래 submit 검사가 하단 토스트로 알려 준다 (10월 6일 수정) --%>
  <form class="form-col" id="requestForm" method="post" action="<%=request.getContextPath()%>/care/requestProc.jsp" novalidate>

    <!-- 1. 돌봄 대상 -->
    <div class="card">
      <div class="card-head">
        <div class="card-num">1</div>
        <h2><%= pageTxt.text("care.requestform.target.title") %></h2>
        <span>필수 항목</span>
      </div>

      <div class="field">
        <label class="title">대상 구분<span class="req">*</span></label>
        <div class="choice-grid" id="targetGroup">
          <div class="choice" data-value="어르신">어르신</div>
          <div class="choice" data-value="장애 가족">장애가 있는 가족</div>
          <div class="choice" data-value="영유아·아동">영유아·아동</div>
          <div class="choice" data-value="기타">기타</div>
        </div>
        <div class="etc-input" id="targetEtcWrap">
          <input class="text-input" id="targetEtc" name="target_etc" maxlength="50" placeholder="돌봄 대상을 직접 입력해주세요">
        </div>
      </div>

      <div class="row2">
        <div class="field">
          <label class="title" id="ageLabel">연령대</label>
          <select id="ageRange" name="age_range">
            <option value="">선택해주세요</option>
          </select>
        </div>
        <div class="field">
          <label class="title">성별</label>
          <%-- target_gender 는 CHAR(1) 이다. '남성' 을 보내면 저장이 통째로 실패한다. --%>
          <select id="genderSel" name="target_gender">
            <option value="">선택 안 함</option>
            <option value="M">남성</option>
            <option value="F">여성</option>
          </select>
        </div>
      </div>

      <div class="field" id="mobilityField">
        <label class="title">거동 상태</label>
        <div class="choice-grid" id="mobilityGroup">
          <div class="choice" data-value="혼자 가능">혼자 가능</div>
          <div class="choice" data-value="부축 필요">부축 필요</div>
          <div class="choice" data-value="휠체어">휠체어</div>
          <div class="choice" data-value="와상">와상</div>
          <div class="choice" data-value="기타">기타</div>
        </div>
        <div class="etc-input" id="mobilityEtcWrap">
          <input class="text-input" id="mobilityEtc" name="mobility_etc" maxlength="50" placeholder="거동 상태를 직접 입력해주세요">
        </div>
      </div>
    </div>

    <!-- 2. 필요한 도움 -->
    <div class="card">
      <div class="card-head">
        <div class="card-num">2</div>
        <h2><%= pageTxt.text("care.requestform.help.title") %></h2>
        <span><%= pageTxt.text("care.requestform.help.sub") %></span>
      </div>
      <div class="field" style="margin-bottom:0">
        <div class="choice-grid" id="helpGroup"></div>
        <div class="etc-input" id="helpEtcWrap">
          <input class="text-input" id="helpEtc" name="help_etc" maxlength="50" placeholder="필요한 도움을 직접 입력해주세요">
        </div>
        <div class="hint"><%= pageTxt.text("care.requestform.help.hint") %></div>
      </div>
    </div>

    <!-- 3. 지역과 일정 -->
    <div class="card">
      <div class="card-head">
        <div class="card-num">3</div>
        <h2><%= pageTxt.text("care.requestform.schedule.title") %></h2>
        <span>필수 항목</span>
      </div>

      <div class="row2">
        <div class="field">
          <label class="title">구<span class="req">*</span></label>
          <select id="guSel" name="gu">
            <option value="">부산광역시 구·군 선택</option>
            <%-- 보호자가 사는 구를 미리 골라 둔다. 대부분 그대로 쓴다. --%>
            <% String[] GU = { "해운대구", "수영구", "남구", "동래구", "부산진구", "연제구", "금정구", "북구", "사상구", "사하구", "강서구", "영도구", "중구", "동구", "서구", "기장군" };
               for (int i = 0; i < GU.length; i++) { %>
            <option<%= GU[i].equals(myGu) ? " selected" : "" %>><%= GU[i] %></option>
            <% } %>
          </select>
        </div>
        <div class="field">
          <label class="title">동</label>
          <input class="text-input" id="dongInput" name="dong" maxlength="20" placeholder="예: 우동">
        </div>
      </div>

      <div class="field">
        <label class="title">돌봄 형태<span class="req">*</span></label>
        <div class="seg" id="careTypeSeg">
          <div data-value="하루">하루</div>
          <div data-value="정기">정기</div>
          <div data-value="기타">기타</div>
        </div>
        <div class="etc-input" id="careTypeEtcWrap">
          <input class="text-input" id="careTypeEtc" name="care_type_etc" maxlength="50" placeholder="돌봄 형태를 직접 입력해주세요">
        </div>
      </div>

      <div class="row2">
        <div class="field">
          <label class="title">시작일<span class="req">*</span></label>
          <input class="text-input" type="date" id="startDate" name="start_date">
        </div>
        <div class="field">
          <label class="title">종료일</label>
          <input class="text-input" type="date" id="endDate" name="end_date">
        </div>
      </div>

      <div class="field">
        <label class="title">요일</label>
        <div class="day-grid" id="dayGroup">
          <div class="day" data-value="월">월</div>
          <div class="day" data-value="화">화</div>
          <div class="day" data-value="수">수</div>
          <div class="day" data-value="목">목</div>
          <div class="day" data-value="금">금</div>
          <div class="day" data-value="토">토</div>
          <div class="day" data-value="일">일</div>
        </div>
      </div>

      <div class="field" style="margin-bottom:0">
        <label class="title">돌봄 시각<span class="req">*</span>
          <span style="font-weight:400;color:#94a19d">(30분 단위 · 추천 일정 점수 계산 기준)</span></label>
        <div class="row2">
          <select id="startTime" name="start_time"></select>
          <select id="endTime"   name="end_time"></select>
        </div>
        <div class="hint" id="timeHint">시작 시각과 종료 시각을 선택해주세요.</div>
      </div>
    </div>

    <!-- 4. 희망 조건 -->
    <div class="card">
      <div class="card-head">
        <div class="card-num">4</div>
        <h2><%= pageTxt.text("care.requestform.cond.title") %></h2>
        <span>선택 항목</span>
      </div>

      <div class="field">
        <label class="title">시간당 희망 금액</label>
        <div class="amount-row">
          <input class="text-input" id="amountInput" name="pay" type="number" min="0" max="1000000" step="10" placeholder="예: 12000">
          <span class="amount-unit">원 / 시간</span>
        </div>
        <div style="margin-top:10px" class="agree-check">
          <input type="checkbox" id="amountNego" name="pay_nego"><label for="amountNego">금액은 협의 가능해요</label>
        </div>
      </div>

      <div class="row2">
        <div class="field">
          <label class="title">돌보미 선호 성별</label>
          <select id="prefGender" name="pref_gender">
            <option value="">상관없음</option>
            <option value="M">남성 선호</option>
            <option value="F">여성 선호</option>
          </select>
        </div>
        <div class="field">
          <label class="title">자격 우대</label>
          <select id="prefCert" name="pref_cert">
            <option value="">상관없음</option>
            <option>요양보호사 자격</option>
            <option>간호조무사 자격</option>
            <option>보육교사 자격</option>
          </select>
        </div>
      </div>

      <div class="field" style="margin-bottom:0">
        <label class="title">기타 조건</label>
        <input class="text-input" id="etcCondition" name="etc_condition" maxlength="200" placeholder="예: 반려동물 있어요, 비흡연자였으면 해요 등">
      </div>
    </div>

    <!-- 5. 상황 설명 -->
    <div class="card">
      <div class="card-head">
        <div class="card-num">5</div>
        <h2><%= pageTxt.text("care.requestform.situation.title") %></h2>
        <span><%= pageTxt.text("care.requestform.situation.sub") %></span>
      </div>

      <div class="field" style="margin-bottom:0">
        <label class="title">자유롭게 상황을 설명해주세요<span class="req">*</span></label>
        <textarea id="situationText" name="situation" rows="5" maxlength="2000" placeholder="예: 퇴원 후 회복 중인 어머니를 돌봐주실 분을 찾습니다. 걷기 힘들어하셔서 부축이 필요하고, 기억력이 예전 같지 않으세요."></textarea>

        <div class="suggest-box">
          <div class="sb-title"><svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 2l2.4 7.6L22 12l-7.6 2.4L12 22l-2.4-7.6L2 12l7.6-2.4z"/></svg> <%= pageTxt.text("care.requestform.suggest.title") %> <span style="font-weight:400;color:#5a8a80"><%= pageTxt.text("care.requestform.suggest.desc") %></span></div>
          <div class="tag-suggest-list" id="suggestList">
            <span class="sb-empty">상황을 입력하면 관련 표현을 찾아 태그를 제안해드려요.</span>
          </div>
        </div>

        <label class="title" style="margin-top:18px"><%= pageTxt.text("care.requestform.manual.title") %></label>
        <p class="hint" style="margin:-4px 0 10px"><%= pageTxt.text("care.requestform.manual.hint") %></p>
        <div class="tag-suggest-list" id="manualTagList" style="margin-bottom:18px">
          <span class="sb-empty">먼저 위에서 돌봄 대상을 골라 주세요.</span>
        </div>


      </div>
    </div>

    <!-- 제안 받기 설정 (MAT-14) -->
    <div class="card">
      <div class="card-head">
        <div class="card-num">6</div>
        <h2><%= pageTxt.text("care.requestform.offer.title") %></h2>
      </div>
      <div class="toggle-row">
        <div>
          <div class="tt"><%= pageTxt.text("care.requestform.offer.label") %></div>
          <div class="ts"><%= pageTxt.text("care.requestform.offer.desc") %></div>
        </div>
        <div class="switch on" id="offerToggle"></div>
      </div>
    </div>

    <!-- 선택형 항목은 hidden 으로 전송 (JS가 값을 채움) -->
    <input type="hidden" name="target"      id="hTarget">
    <input type="hidden" name="mobility"    id="hMobility">
    <input type="hidden" name="help_list"   id="hHelp">
    <input type="hidden" name="care_type"   id="hCareType">
    <input type="hidden" name="day_bit"     id="hDayBit"   value="0000000">
    <input type="hidden" name="tag_list"    id="hTags">
    <input type="hidden" name="offer_yn"    id="hOffer"    value="Y">
<% if (edit != null) { %>
    <%-- 이 값이 있으면 requestProc 가 새로 넣지 않고 고친다 --%>
    <input type="hidden" name="request_no" value="<%= edit.getRequestNo() %>">
<% } %>

    <div class="submit-bar">
      <button type="button" class="btn btn-ghost" onclick="history.back()">취소</button>
      <button type="submit" class="btn btn-primary"><%= edit == null
          ? "요청서 등록하고 돌보미 추천받기" : "고친 내용 저장하고 추천 다시 받기" %></button>
    </div>
  </form>

  <!-- 사이드바 -->
  <div class="side-col">
    <div class="side-card">
      <h3><%= pageTxt.text("care.requestform.flow.title") %></h3>
      <div class="flow-item on">
        <div class="flow-dot">1</div>
        <div><b><%= pageTxt.text("care.requestform.flow.1") %></b><small><%= pageTxt.text("care.requestform.flow.1.desc") %></small></div>
      </div>
      <div class="flow-item">
        <div class="flow-dot">2</div>
        <div><b><%= pageTxt.text("care.requestform.flow.2") %></b><small><%= pageTxt.text("care.requestform.flow.2.desc") %></small></div>
      </div>
      <div class="flow-item">
        <div class="flow-dot">3</div>
        <div><b><%= pageTxt.text("care.requestform.flow.3") %></b><small><%= pageTxt.text("care.requestform.flow.3.desc") %></small></div>
      </div>
      <div class="flow-item">
        <div class="flow-dot">4</div>
        <div><b><%= pageTxt.text("care.requestform.flow.4") %></b><small><%= pageTxt.text("care.requestform.flow.4.desc") %></small></div>
      </div>
      <div class="flow-item">
        <div class="flow-dot">5</div>
        <div><b><%= pageTxt.text("care.requestform.flow.5") %></b><small><%= pageTxt.text("care.requestform.flow.5.desc") %></small></div>
      </div>
    </div>

    <div class="side-card">
      <h3><%= pageTxt.text("care.requestform.summary.title") %></h3>
      <div class="summary-row"><span>대상</span><span id="sumTarget">-</span></div>
      <div class="summary-row"><span>필요한 도움</span><span id="sumHelp">-</span></div>
      <div class="summary-row"><span>지역</span><span id="sumRegion">-</span></div>
      <div class="summary-row"><span>돌봄 형태</span><span id="sumType">-</span></div>
      <div class="summary-row"><span>돌봄 시각</span><span id="sumSlot">-</span></div>
      <div class="summary-row"><span>희망 금액</span><span id="sumAmount">-</span></div>
      <div class="summary-row"><span>상황 태그</span><span id="sumTags">-</span></div>
    </div>

    <div class="notice-mini">
      <%= pageTxt.text("care.requestform.notice") %>
    </div>
  </div>
</main>

<script>
/* ---------- 상태 ---------- */
const state = {
  target: null,
  targetEtc: '',
  mobility: null,
  mobilityEtc: '',
  help: new Set(),
  helpEtc: '',
  gu: '', dong: '',
  careType: null, careTypeEtc: '',
  days: new Set(),
  slots: new Set(),
  confirmedTags: new Map(),      // 코드 → 이름. DB 에는 코드를 저장한다
};

/* ---------- 대상별 하위 옵션 정의 (대상에 따라 항목 변경, 3.3 요청서 구성 반영) ---------- */
const HELP_OPTIONS = {
  '어르신': ['식사 보조','병원 동행','투약 확인','이동·외출 보조','목욕·위생 보조','말벗·산책','간단한 가사','야간 돌봄','기타'],
  '장애 가족': ['식사 보조','병원 동행','투약 확인','이동·외출 보조','목욕·위생 보조','의사소통 보조','간단한 가사','야간 돌봄','기타'],
  '영유아·아동': ['수유·이유식 보조','병원 동행','투약 확인','등하원·외출 보조','목욕·위생 보조','놀이·학습 보조','간단한 가사','야간 돌봄','기타'],
  '기타': ['식사 보조','병원 동행','투약 확인','이동·외출 보조','목욕·위생 보조','말벗·산책','간단한 가사','야간 돌봄','기타'],
};
const AGE_OPTIONS = {
  '어르신': ['60대','70대','80대','90대 이상'],
  '장애 가족': ['10대 미만','10~20대','30~40대','50대 이상'],
  '영유아·아동': ['0~12개월','1~3세','4~7세','8세 이상'],
  '기타': ['영유아','아동·청소년','성인','어르신'],
};

/* ---------- 상황 설명 → 상황 태그 자동 제안용 단어 사전 ----------
   tag 테이블의 keywords 를 그대로 내려받은 것이다 (ADM-06 에서 관리자가 고친다).
   code 가 DB 에 저장할 값이고, tag 는 화면에 보이는 이름이다.
   target 은 그 태그가 어느 대상의 것인지다. 비어 있으면 대상을 가리지 않는다. */
const TAG_DICTIONARY = [
<%
  for (int i = 0; i < tagList.size(); i++) {
      TagBean tg = tagList.get(i);
      String kw = tg.getKeywords() == null ? "" : tg.getKeywords();
      StringBuffer sbw = new StringBuffer();
      String[] ws = kw.split(",");
      for (int k = 0; k < ws.length; k++) {
          if ("".equals(ws[k].trim())) continue;
          if (sbw.length() > 0) sbw.append(",");
          sbw.append("'").append(js(ws[k].trim())).append("'");
      }
%>
  { code:'<%= js(tg.getTagCode()) %>', tag:'<%= js(tg.getTagName()) %>',
    target:'<%= tg.getTargetType() == null ? "" : js(tg.getTargetType()) %>',    words:[<%= sbw.toString() %>] },
<% } %>
];

/* ---------- 유틸 ---------- */
function toast(msg){
  const t = document.getElementById('toast');
  document.getElementById('toastText').textContent = msg;
  t.classList.add('show');
  clearTimeout(window.__toastTimer);
  window.__toastTimer = setTimeout(()=>t.classList.remove('show'), 1800);
}

/* ---------- 1. 돌봄 대상 ---------- */
const targetGroup = document.getElementById('targetGroup');
targetGroup.addEventListener('click', e=>{
  const el = e.target.closest('.choice'); if(!el) return;
  [...targetGroup.children].forEach(c=>c.classList.remove('selected'));
  el.classList.add('selected');
  state.target = el.dataset.value;
  document.getElementById('targetEtcWrap').classList.toggle('show', state.target === '기타');

  // 연령대 옵션 갱신
  const ageSel = document.getElementById('ageRange');
  ageSel.innerHTML = '<option value="">선택해주세요</option>' +
    (AGE_OPTIONS[state.target]||[]).map(a=>`<option>${a}</option>`).join('');

  // 거동 상태 필드는 영유아·아동일 때는 숨김
  document.getElementById('mobilityField').style.display = (state.target === '영유아·아동') ? 'none' : 'block';

  // 필요한 도움 옵션 갱신
  renderHelpOptions(state.target);
  renderManualTags();          // 상황 태그도 그 대상에 맞는 것만 다시 그린다
  updateSummary();
});

document.getElementById('targetEtc').addEventListener('input', e=> state.targetEtc = e.target.value);

const mobilityGroup = document.getElementById('mobilityGroup');
mobilityGroup.addEventListener('click', e=>{
  const el = e.target.closest('.choice'); if(!el) return;
  [...mobilityGroup.children].forEach(c=>c.classList.remove('selected'));
  el.classList.add('selected');
  state.mobility = el.dataset.value;
  document.getElementById('mobilityEtcWrap').classList.toggle('show', state.mobility === '기타');
});
document.getElementById('mobilityEtc').addEventListener('input', e=> state.mobilityEtc = e.target.value);

/* ---------- 2. 필요한 도움 (대상에 따라 항목 변경) ---------- */
function renderHelpOptions(target){
  const wrap = document.getElementById('helpGroup');
  const opts = HELP_OPTIONS[target] || HELP_OPTIONS['기타'];
  state.help.clear();
  document.getElementById('helpEtcWrap').classList.remove('show');
  wrap.innerHTML = opts.map(o=>`<div class="choice multi" data-value="${o}">${o}</div>`).join('');
}
document.getElementById('helpGroup').addEventListener('click', e=>{
  const el = e.target.closest('.choice'); if(!el) return;
  const v = el.dataset.value;
  el.classList.toggle('selected');
  if(el.classList.contains('selected')) state.help.add(v); else state.help.delete(v);
  document.getElementById('helpEtcWrap').classList.toggle('show', state.help.has('기타'));
  updateSummary();
});
document.getElementById('helpEtc').addEventListener('input', e=> state.helpEtc = e.target.value);

/* ---------- 3. 지역과 일정 ---------- */
document.getElementById('guSel').addEventListener('change', e=>{ state.gu = e.target.value; updateSummary(); });
document.getElementById('dongInput').addEventListener('input', e=>{ state.dong = e.target.value; updateSummary(); });

const careTypeSeg = document.getElementById('careTypeSeg');
careTypeSeg.addEventListener('click', e=>{
  const el = e.target.closest('div'); if(!el || !el.dataset.value) return;
  [...careTypeSeg.children].forEach(c=>c.classList.remove('selected'));
  el.classList.add('selected');
  state.careType = el.dataset.value;
  document.getElementById('careTypeEtcWrap').classList.toggle('show', state.careType === '기타');
  updateSummary();
});
document.getElementById('careTypeEtc').addEventListener('input', e=> state.careTypeEtc = e.target.value);

const dayGroup = document.getElementById('dayGroup');
dayGroup.addEventListener('click', e=>{
  const el = e.target.closest('.day'); if(!el) return;
  el.classList.toggle('selected');
  const v = el.dataset.value;
  if(el.classList.contains('selected')) state.days.add(v); else state.days.delete(v);
  updateSummary();
});

/* 30분 단위 시각 선택 — 00:00 ~ 23:30 */
const startSel = document.getElementById('startTime');
const endSel   = document.getElementById('endTime');
(function buildTimeOptions(){
  let opts = '<option value="">선택</option>';
  for(let m = 0; m < 24*60; m += 30){
    const t = String(Math.floor(m/60)).padStart(2,'0') + ':' + String(m%60).padStart(2,'0');
    opts += `<option value="${t}">${t}</option>`;
  }
  startSel.innerHTML = opts.replace('>선택<', '>시작 시각<');
  endSel.innerHTML   = opts.replace('>선택<', '>종료 시각<');
})();

function toMin(t){ const [a,b] = t.split(':').map(Number); return a*60 + b; }

/* 자정을 넘으면 익일로 계산한다 (야간 돌봄) */
function careMinutes(){
  const s = startSel.value, e = endSel.value;
  if(!s || !e) return null;
  let sm = toMin(s), em = toMin(e);
  if(em <= sm) em += 1440;
  return { sm, em, len: em - sm, overnight: em > 1440 };
}

function renderTimeHint(){
  const r = careMinutes();
  const hint = document.getElementById('timeHint');
  if(!r){ hint.textContent = '시작 시각과 종료 시각을 선택해주세요.'; return; }
  const hh = Math.floor(r.len/60), mm = r.len%60;
  hint.textContent = `${startSel.value} ~ ${endSel.value}`
    + (r.overnight ? ' (익일)' : '')
    + ` · 하루 ${hh}시간${mm ? ' '+mm+'분' : ''}`;
}
startSel.addEventListener('change', ()=>{ renderTimeHint(); updateSummary(); });
endSel.addEventListener('change',   ()=>{ renderTimeHint(); updateSummary(); });

/* ---------- 4. 희망 조건 ---------- */
document.getElementById('amountNego').addEventListener('change', e=>{
  document.getElementById('amountInput').disabled = e.target.checked;
  document.getElementById('amountInput').placeholder = e.target.checked ? '협의 가능' : '예: 12000';
  updateSummary();
});
document.getElementById('amountInput').addEventListener('input', updateSummary);

/* ---------- 5. 상황 설명 + 자동 태그 제안 (MAT-02) ---------- */
const situationText = document.getElementById('situationText');
const suggestList = document.getElementById('suggestList');

situationText.addEventListener('input', ()=>{
  const text = situationText.value;
  const found = TAG_DICTIONARY.filter(d => d.words.some(w => text.includes(w)));

  if(text.trim() === ''){
    suggestList.innerHTML = '<span class="sb-empty">상황을 입력하면 관련 표현을 찾아 태그를 제안해드려요.</span>';
    return;
  }
  if(found.length === 0){
    suggestList.innerHTML = '<span class="sb-empty">일치하는 표현을 찾지 못했어요. 아래 목록에서 직접 고르실 수 있어요.</span>';
    return;
  }
  suggestList.innerHTML = found.map(f=>{
    const added = state.confirmedTags.has(f.code);
    return `<span class="tag-pill ${added?'added':''}" data-code="${f.code}" data-tag="${f.tag}">
      <span class="plus">${added?'✓':'+'}</span>${f.tag}
    </span>`;
  }).join('');
});

suggestList.addEventListener('click', e=>{
  const el = e.target.closest('.tag-pill'); if(!el) return;
  const code = el.dataset.code;
  if(state.confirmedTags.has(code)){
    state.confirmedTags.delete(code);
  }else{
    state.confirmedTags.set(code, el.dataset.tag);
  }
  renderConfirmedTags();
  situationText.dispatchEvent(new Event('input'));
});

/* 고른 태그가 바뀌면 화면을 맞춘다.
   따로 "확정된 태그" 상자를 두지 않는다. 목록 칩에 ✓ 가 붙고 오른쪽 요약에도 나오므로
   자리만 차지하고, 태그가 없을 때와 있을 때 높이가 달라져 화면이 흔들렸다. */
function renderConfirmedTags(){
  renderManualTags();
  updateSummary();
}
/* ---------- 6. 제안 받기 토글 (MAT-14) ---------- */
const offerToggle = document.getElementById('offerToggle');
let offerOn = true;
offerToggle.addEventListener('click', ()=>{
  offerOn = !offerOn;
  offerToggle.classList.toggle('on', offerOn);
  updateSummary();
});

/* ---------- 요약 갱신 ---------- */
function updateSummary(){
  document.getElementById('sumTarget').textContent = state.target || '-';
  document.getElementById('sumHelp').textContent = state.help.size ? [...state.help].join(', ') : '-';
  document.getElementById('sumRegion').textContent = (state.gu || state.dong) ? `${state.gu} ${state.dong}`.trim() : '-';
  document.getElementById('sumType').textContent = state.careType || '-';
  const tr = (typeof careMinutes === 'function') ? careMinutes() : null;
  document.getElementById('sumSlot').textContent =
    tr ? `${startSel.value} ~ ${endSel.value}` + (tr.overnight ? ' (익일)' : '') : '-';
  const amountVal = document.getElementById('amountInput').value;
  const nego = document.getElementById('amountNego').checked;
  document.getElementById('sumAmount').textContent = nego ? '협의 가능' : (amountVal ? `${Number(amountVal).toLocaleString()}원/시간` : '-');
  document.getElementById('sumTags').textContent =
    state.confirmedTags.size ? [...state.confirmedTags.values()].join(', ') : '-';
  if(typeof syncHidden === 'function'){ syncHidden(); syncEndDate(); }
}

/* ---------- 추가: 폼 전송용 값 조립 ---------- */
const DAY_ORDER = ['월','화','수','목','금','토','일'];   // 7자리 비트. 시각은 TIME 두 컬럼으로 저장
function bitOf(order, set){ return order.map(k=> set.has(k) ? '1' : '0').join(''); }

/* 화면에 보이는 말 → DB 코드 (DB 설계서 5.2)
   필요한 도움(HELP)은 돌보미의 가능 업무(TASK)와 같은 한글 이름으로 저장하므로 바꾸지 않는다. */
const TARGET_CODE   = { '어르신':'SENIOR', '장애 가족':'DISABLED', '영유아·아동':'INFANT', '기타':'ETC' };
const MOBILITY_CODE = { '혼자 가능':'ALONE', '부축 필요':'HELP', '휠체어':'WHEEL', '와상':'BED', '기타':'ETC' };
const CARETYPE_CODE = { '하루':'ONEDAY', '정기':'REGULAR', '기타':'ETC' };
function codeOf(map, v){ return v ? (map[v] || '') : ''; }
function nameOf(map, code){ for (const k in map) if (map[k] === code) return k; return null; }

function syncHidden(){
  document.getElementById('hTarget').value   = codeOf(TARGET_CODE,   state.target);
  document.getElementById('hMobility').value = codeOf(MOBILITY_CODE, state.mobility);
  document.getElementById('hHelp').value     = [...state.help].join(',');
  document.getElementById('hCareType').value = codeOf(CARETYPE_CODE, state.careType);
  document.getElementById('hDayBit').value   = bitOf(DAY_ORDER,  state.days);
  /* DB 에는 이름이 아니라 코드를 보낸다 */
  document.getElementById('hTags').value     = [...state.confirmedTags.keys()].join(',');
  document.getElementById('hOffer').value    = offerOn ? 'Y' : 'N';
}

/* 돌봄 형태가 하루면 종료일과 요일은 받지 않는다.
   하루 돌봄의 요일은 저장할 때 시작일의 요일로 정해진다 (requestProc, 10월 6일 수정) */
function syncEndDate(){
  const f = document.getElementById('endDate').closest('.field');
  const one = (state.careType === '하루');
  f.style.visibility = one ? 'hidden' : 'visible';
  if(one) document.getElementById('endDate').value = '';
  document.getElementById('dayGroup').closest('.field').style.display = one ? 'none' : '';
  if(one && state.days.size){
    state.days.clear();
    [...document.getElementById('dayGroup').children].forEach(c=>c.classList.remove('selected'));
    syncHidden();
  }
}

/* 목록에서 상황 태그 직접 고르기 (MAT-02)
   상황 태그가 열아홉 개나 되어 드롭다운에서 하나하나 찾기 번거로웠다.
   고른 대상의 태그만 남기면 어르신 열한 개, 아이 일곱 개로 줄어든다.
   target 이 비어 있는 태그(야간 돌봄 · 주말 돌봄 · 응급 상황 대비)는 늘 함께 나온다. */
const manualTagList = document.getElementById('manualTagList');

function renderManualTags(){
  const code = TARGET_CODE[state.target] || '';
  if(!code){
    manualTagList.innerHTML = '<span class="sb-empty">먼저 위에서 돌봄 대상을 골라 주세요.</span>';
    return;
  }
  const list = TAG_DICTIONARY.filter(d => !d.target || d.target === code);
  if(list.length === 0){
    manualTagList.innerHTML = '<span class="sb-empty">이 대상에 등록된 상황 태그가 없어요.</span>';
    return;
  }
  manualTagList.innerHTML = list.map(d=>{
    const added = state.confirmedTags.has(d.code);
    return `<span class="tag-pill ${added?'added':''}" data-code="${d.code}" data-tag="${d.tag}">
      <span class="plus">${added?'✓':'+'}</span>${d.tag}
    </span>`;
  }).join('');
}

manualTagList.addEventListener('click', e=>{
  const el = e.target.closest('.tag-pill'); if(!el) return;
  const code = el.dataset.code;
  if(state.confirmedTags.has(code)) state.confirmedTags.delete(code);
  else                              state.confirmedTags.set(code, el.dataset.tag);
  renderConfirmedTags();
  situationText.dispatchEvent(new Event('input'));
});

/* 필수 항목 확인 후 전송 */
document.getElementById('requestForm').addEventListener('submit', e=>{
  syncHidden();
  const miss = [];
  if(!state.target)                          miss.push('대상 구분');
  if(!state.gu)                              miss.push('구');
  if(!state.careType)                        miss.push('돌봄 형태');
  if(!document.getElementById('startDate').value) miss.push('시작일');
  if(state.careType && state.careType !== '하루' && state.days.size === 0) miss.push('요일');
  if(!startSel.value || !endSel.value)       miss.push('돌봄 시각');
  if(!situationText.value.trim())            miss.push('상황 설명');
  if(miss.length){
    e.preventDefault();
    toast(miss[0] + ' 항목을 입력해주세요', true);
    return;
  }
  /* 서버(requestProc)도 같은 것을 본다. 여기서 먼저 알려 주면 다시 왔다 갔다 하지 않는다 (10월 6일 추가) */
  const sd = document.getElementById('startDate').value, ed = document.getElementById('endDate').value;
  /* 오늘 날짜는 이 컴퓨터 시각으로 구한다. toISOString 은 세계 표준시라 한국 0~9시에는 어제가 된다 (10월 8일 수정) */
  const now0 = new Date();
  const today = now0.getFullYear() + '-' + String(now0.getMonth() + 1).padStart(2, '0') + '-' + String(now0.getDate()).padStart(2, '0');
  let bad = null;
  /* 희망 금액 — 10원 단위, 0 ~ 1,000,000원 (지민 님과 정한 기준, 10월 6일) */
  const amt = document.getElementById('amountInput');
  const pay = amt.disabled || amt.value === '' ? 0 : Number(amt.value);
  /* 24시간 돌봄은 받지 않는다. 시작과 종료가 같으면 24시간이므로 막는다 (최대 23시간 30분) */
  if(startSel.value === endSel.value)  bad = '시작 시각과 종료 시각이 같아요. 돌봄은 최대 23시간 30분까지예요';
  else if(!Number.isInteger(pay) || pay < 0 || pay > 1000000) bad = '희망 금액은 0원부터 1,000,000원까지 적어 주세요';
  else if(pay % 10 !== 0)              bad = '희망 금액은 10원 단위로 적어 주세요';
  else if(sd < today)                  bad = '시작일이 지났어요. 오늘이나 그 뒤 날짜로 골라 주세요';
  else if(ed && ed < sd)               bad = '종료일이 시작일보다 앞이에요';
  if(bad){ e.preventDefault(); toast(bad, true); }
});

/* ---------- 초기화 ---------- */
renderHelpOptions('기타');
renderTimeHint();
document.getElementById('mobilityField').style.display = 'block';

/* 구 목록은 서버에서 보호자의 구를 미리 골라 둔다. 상태에도 옮겨 두지 않으면
   구를 다시 고르지 않은 채 제출했을 때 "구 항목을 입력해주세요" 가 뜬다. */
state.gu = document.getElementById('guSel').value;

<% if (fill != null) {
     /* 상황 태그 코드 → 이름 */
     StringBuffer sbTag = new StringBuffer();
     for (int i = 0; i < editTag.size(); i++) {
         for (int k = 0; k < tagList.size(); k++) {
             if (tagList.get(k).getTagCode().equals(editTag.get(i))) {
                 sbTag.append("['").append(js(editTag.get(i))).append("','")
                      .append(js(tagList.get(k).getTagName())).append("'],");
             }
         }
     }
     StringBuffer sbHelp = new StringBuffer();
     for (int i = 0; i < editHelp.size(); i++) sbHelp.append("'").append(js(editHelp.get(i))).append("',");
%>
/* ---------- 고치기 : 저장된 값을 채운다 (MAT-03) ----------
   저장하다 막혀서 돌아온 경우에도 이 함수가 방금 적은 값으로 다시 채운다 (fill = back, 10월 6일 수정) */
(function fillEdit(){
  const E = {
    target:'<%= js(fill.getTargetType()) %>', targetEtc:'<%= js(fill.getTargetEtc()) %>',
    age:'<%= js(fill.getAgeRange()) %>', gender:'<%= js(fill.getTargetGender()) %>',
    mobility:'<%= js(fill.getMobility()) %>', mobilityEtc:'<%= js(fill.getMobilityEtc()) %>',
    help:[<%= sbHelp %>], helpEtc:'<%= js(fillHelpEtc) %>',
    dong:'<%= js(fill.getDong()) %>',
    careType:'<%= js(fill.getCareType()) %>', careTypeEtc:'<%= js(fill.getCareTypeEtc()) %>',
    startDate:'<%= js(fill.getStartDate()) %>', endDate:'<%= js(fill.getEndDate()) %>',
    dayBit:'<%= js(fill.getDayBit()) %>',
    startTime:'<%= fill.getStartTime() == null || fill.getStartTime().length() < 5 ? "" : js(fill.getStartTime().substring(0, 5)) %>',
    endTime:'<%= fill.getEndTime() == null || fill.getEndTime().length() < 5 ? "" : js(fill.getEndTime().substring(0, 5)) %>',
    pay:<%= fill.getPay() %>, payNego:'<%= js(fill.getPayNego()) %>',
    prefGender:'<%= js(fill.getPrefGender()) %>', prefCert:'<%= js(fill.getPrefCert()) %>',
    etc:'<%= js(fill.getEtcCondition()) %>', situation:'<%= js(fill.getSituation()) %>',
    tags:[<%= sbTag %>], offer:'<%= js(fill.getOfferYn()) %>'
  };
  const pick = (groupId, value) => {
    const el = [...document.getElementById(groupId).children].find(c => c.dataset.value === value);
    if (el) el.click();
  };

  /* 대상을 먼저 눌러야 연령대와 필요한 도움 목록이 그 대상에 맞게 만들어진다 */
  pick('targetGroup', nameOf(TARGET_CODE, E.target));
  document.getElementById('targetEtc').value = E.targetEtc;   state.targetEtc = E.targetEtc;
  document.getElementById('ageRange').value  = E.age;
  document.getElementById('genderSel').value = E.gender;
  pick('mobilityGroup', nameOf(MOBILITY_CODE, E.mobility));
  document.getElementById('mobilityEtc').value = E.mobilityEtc; state.mobilityEtc = E.mobilityEtc;
  E.help.forEach(h => pick('helpGroup', h));
  document.getElementById('helpEtc').value = E.helpEtc;  state.helpEtc = E.helpEtc;

  document.getElementById('dongInput').value = E.dong;  state.dong = E.dong;
  pick('careTypeSeg', nameOf(CARETYPE_CODE, E.careType));
  document.getElementById('careTypeEtc').value = E.careTypeEtc; state.careTypeEtc = E.careTypeEtc;
  document.getElementById('startDate').value = E.startDate;
  document.getElementById('endDate').value   = E.endDate;
  for (let i = 0; i < 7; i++) if (E.dayBit.charAt(i) === '1') pick('dayGroup', DAY_ORDER[i]);
  startSel.value = E.startTime;  endSel.value = E.endTime;  renderTimeHint();

  if (E.payNego === 'Y') document.getElementById('amountNego').click();
  else if (E.pay > 0)    document.getElementById('amountInput').value = E.pay;
  document.getElementById('prefGender').value   = E.prefGender;
  document.getElementById('prefCert').value     = E.prefCert;
  document.getElementById('etcCondition').value = E.etc;

  situationText.value = E.situation;
  E.tags.forEach(t => state.confirmedTags.set(t[0], t[1]));
  renderConfirmedTags();
  situationText.dispatchEvent(new Event('input'));

  if (E.offer === 'N') offerToggle.click();
})();

<% } else if (!"".equals(myTargetName)) { %>
/* ---------- 새 요청서 : 돌봄 프로필의 대상을 미리 골라 둔다 (MEM-06) ---------- */
/* 클래스만 붙이지 않고 실제로 눌러야 연령대·필요한 도움·상황 태그 목록이
   그 대상에 맞게 함께 만들어진다. 고치기(fillEdit)와 같은 방식이다. */
(function fillMyTarget(){
  const el = [...targetGroup.children].find(c => c.dataset.value === '<%= js(myTargetName) %>');
  if (!el) return;
  el.click();
  const etc = '<%= js(myTargetEtc) %>';
  if (etc) { document.getElementById('targetEtc').value = etc; state.targetEtc = etc; }
})();

<% } %>
renderManualTags();
updateSummary();
<% if (backErr != null) { %>
/* 저장하다 막힌 이유를 알려 준다. 적은 값은 위에서 다시 채웠다 */
alert('<%= js(backErr) %>');
<% } %>
</script>

<%@ include file="/inc/bottom.jsp" %>
