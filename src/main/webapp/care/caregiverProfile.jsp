<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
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
%>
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
    <h1>돌보미 프로필</h1>
    <p>매칭이 확정되기 전에는 실명과 연락처가 공개되지 않습니다.</p>
  </div>
</section>

<main>
  <div class="detail-col">

    <%-- TODO : c.getName() 의 성만 표시. 확정 후에는 실명 --%>
    <div class="profile-top">
      <div class="photo">김</div>
      <div class="ptext">
        <h1>김○○ 돌보미 <span class="badge b-mint">우수</span></h1>
        <div class="sub2">여성 · 50대 · 해운대구, 수영구, 남구</div>
        <div class="metric">
          <div><b class="star">4.9</b>평균 평점</div>
          <div><b>12</b>후기</div>
          <div><b>18</b>매칭 완료</div>
          <div><b>94%</b>응답률</div>
          <div><b>7</b>답변 채택</div>
        </div>
      </div>
    </div>

    <div class="blk">
      <h2>돌봄 가능 조건</h2>
      <dl class="dl">
        <dt>돌볼 수 있는 대상</dt>
        <dd class="chips"><span class="chip">어르신</span><span class="chip">장애가 있는 가족</span></dd>
        <dt>가능한 업무</dt>
        <dd class="chips">
          <span class="chip">식사 보조</span><span class="chip">병원 동행</span>
          <span class="chip">투약 확인</span><span class="chip">이동·외출 보조</span>
          <span class="chip">말벗·산책</span>
        </dd>
        <dt>가능 요일</dt>
        <dd>월 · 수 · 금 <span style="color:#9ba7a4">(1010100)</span></dd>
        <dt>가능 시각</dt>
        <dd>09:00 ~ 18:00</dd>
        <dt>시간당 희망 금액</dt>
        <dd><b>15,000원</b> <span style="color:#9ba7a4">협의 가능</span></dd>
      </dl>
    </div>

    <div class="blk">
      <h2>돌봄 경험</h2>
      <p style="font-size:13px;color:var(--sub);margin-bottom:10px">
        본인이 등록한 것과 매칭이 완료될 때마다 자동으로 쌓인 것이 함께 표시됩니다.</p>
      <div class="chips">
        <span class="chip on">치매 초기 <small>3회</small></span>
        <span class="chip on">거동 불편 <small>5회</small></span>
        <span class="chip on">퇴원 후 회복기 <small>2회</small></span>
        <span class="chip">재활 중</span>
      </div>
    </div>

    <div class="blk">
      <h2>자격과 경력</h2>
      <dl class="dl">
        <dt>보유 자격</dt>
        <dd class="chips"><span class="chip">요양보호사</span><span class="chip">치매전문교육 이수</span></dd>
        <dt>돌봄 경력</dt>
        <dd>5년</dd>
        <dt>주요 경력</dt>
        <dd>○○요양원 요양보호사 3년, 가정 방문 요양 2년</dd>
      </dl>
      <p class="hide-note">자격증 사본은 관리자만 확인할 수 있습니다.</p>
    </div>

    <div class="blk">
      <h2>자기소개</h2>
      <p style="font-size:14px;line-height:1.8;color:#44544f;margin:0">
        어르신 돌봄을 5년째 하고 있습니다. 거동이 불편하신 분들의 이동을 돕는 일에 익숙하고,
        병원 동행은 예약부터 수납까지 함께 챙깁니다. 말벗이 필요하신 분들과도 편하게 지냅니다.
      </p>
    </div>

    <div class="blk">
      <h2>돌보미 후기 <span style="font-weight:400;color:#9ba7a4;font-size:14px">12</span></h2>
      <%-- TODO : for (CareRequestBean r : reviews) { ... } --%>
      <div class="review">
        <div class="rh"><b>보호자 이○○</b><span class="star">★★★★★</span><span>2026-09-02</span></div>
        <p>어머니가 퇴원하신 뒤 한 달 동안 도와주셨습니다. 병원 동행 때 항상 먼저 준비해 주셔서 마음이 놓였어요.</p>
      </div>
      <div class="review">
        <div class="rh"><b>보호자 박○○</b><span class="star">★★★★☆</span><span>2026-08-14</span></div>
        <p>치매 초기 아버지를 맡아주셨는데 같은 이야기를 반복해도 끝까지 들어주셨습니다.</p>
      </div>
    </div>
  </div>

  <!-- 우측 액션 -->
  <div class="side-col">
    <%-- 추천 결과에서 들어온 경우에만 추천 이유를 보여준다 --%>
    <div class="why">
      <b>이 돌보미를 추천한 이유</b>
      요청 일정과 모두 일치 · 필요한 도움 모두 가능 · 치매 초기 돌봄 경험 3회
    </div>

    <div class="act-card">
      <h3>연락하기</h3>
      <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/chat.jsp?id=<%=cgvId%>&request_no=<%=reqNo%>">문의하기</a>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/requestSend.jsp?id=<%=cgvId%>">돌봄 요청 보내기</a>
      <p class="hide-note">
        매칭이 확정되면 실명, 연락처, 상세 주소가 서로에게 공개됩니다.
        같은 요청서에서 동시에 문의할 수 있는 돌보미는 최대 5명입니다.
      </p>
    </div>

    <div class="act-card">
      <h3>현재 구직 공고</h3>
      <dl class="dl" style="grid-template-columns:76px 1fr;font-size:13px">
        <dt>가능 기간</dt><dd>2026-10-01 ~ 12-31</dd>
        <dt>형태</dt><dd>정기</dd>
        <dt>희망 금액</dt><dd>시간당 15,000원</dd>
      </dl>
      <p style="font-size:13px;color:#44544f;margin:12px 0 0;line-height:1.7">
        평일 오전부터 오후까지 가능합니다. 해운대구 중심으로 활동합니다.</p>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
