<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
  public String getTargetTypeLabel(String t) {
      if ("SENIOR".equals(t)) return "어르신";
      if ("DISABLED".equals(t)) return "장애인";
      if ("INFANT".equals(t)) return "영유아·아동";
      return "기타";                                        // ETC 같은 코드가 그대로 나오지 않게 한다
  }

  /** 돌봄 대상 — 그 밖(ETC)이면 요청서에 직접 적은 말을 쓴다 */
  public String getTargetLabel(String t, String etc) {
      if ("ETC".equals(t) && etc != null && !"".equals(etc.trim())) return h(etc.trim());
      return getTargetTypeLabel(t);
  }

  /** 돌봄 형태 — 기타(ETC)이면 요청서에 직접 적은 말을 쓴다 */
  public String getCareTypeLabel(String t, String etc) {
      if ("ONEDAY".equals(t)) return "하루";
      if ("REGULAR".equals(t)) return "정기";
      return (etc != null && !"".equals(etc.trim())) ? h(etc.trim()) : "기타";
  }

  public String getGenderLabel(String g) {
      if ("M".equals(g)) return "남성";
      if ("F".equals(g)) return "여성";
      return "";
  }

  public String getDayBitLabel(String bit) {
      if (bit == null || bit.length() != 7) return "";
      String[] days = {"월", "화", "수", "목", "금", "토", "일"};
      StringBuilder sb = new StringBuilder();
      for (int i = 0; i < 7; i++) {
          if (bit.charAt(i) == '1') {
              if (sb.length() > 0) sb.append(" · ");
              sb.append(days[i]);
          }
      }
      return sb.toString();
  }

  static String h(String v) {
      if (v == null) return "";
      return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
  }

  static String hm(String t) {            // 09:00:00 → 09:00
      return (t != null && t.length() >= 5) ? t.substring(0, 5) : (t == null ? "" : t);
  }

  static String ymd(String d) {           // 2026-09-29 00:00:00.0 → 2026-09-29
      return (d != null && d.length() >= 10) ? d.substring(0, 10) : (d == null ? "" : d);
  }
%>
<%
/* 화면 8 · 매칭 상세   담당 : 케어 ②
   기능 : MAT-09 ~ MAT-13 / 테이블 : care_link, care_request, caregiver
   ── 보호자와 돌보미만 들어온다. 문의 중일 때부터 열 수 있고, 연결 상태에 따라 보이는 내용이 달라진다.
      · 문의·제안·거절·종료 : 상대 이름은 가려서 보이고 연락처·상세 주소는 보이지 않는다
      · 확정(진행 중)·완료·후기 : 실명, 연락처, 주소가 공개된다
      · 취소 : 다시 가려진다
   ── 5단계(문의 → 제안 → 진행 중 → 완료 → 후기)는 연결·요청서 상태로 계산한다 (MatchMgr.stage).
   ── 조건(기간·금액)은 제안서(care_link.offer_*)를 따른다. 제안서가 바뀌면 여기도 바뀌고, 요청서는 그대로다.
   ── 완료는 보호자가 계약 종료일이 지난 뒤에만, 취소는 계약 종료일 전까지만 할 수 있다. */
   request.setAttribute("menu",  "chat");
   request.setAttribute("title", "매칭 상세");

   String myId = (String) session.getAttribute("idKey");
   if (myId == null) {
   	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url="
   	    + java.net.URLEncoder.encode("/care/matchDetail.jsp?" + (request.getQueryString() == null ? "" : request.getQueryString()), "UTF-8"));
   	return;
   }

   int linkNo = 0;
   try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e2) {}

   MatchMgr mgr = new MatchMgr();
   /* 취소·완료·후기 처리는 요청서 번호로 끝나므로 request_no 로도 들어올 수 있다. 확정된 연결 번호를 다시 찾는다 */
   if (linkNo == 0) {
       try { linkNo = mgr.getMatchLinkNo(Integer.parseInt(request.getParameter("request_no")), myId); } catch (Exception e2) {}
   }
   CareLinkBean link = (linkNo == 0) ? null : new ChatMgr().getLink(linkNo, myId);     // 상대 이름은 확정 전이면 가려져 있다

   if (link == null || !mgr.isMember(linkNo, myId)) {
       out.println("<script>alert('유효하지 않거나 접근 권한이 없는 매칭 상세입니다.'); history.back();</script>");
       return;
   }

   CareRequestBean req = mgr.getRequest(link.getRequestNo());
   if (req == null) {
       out.println("<script>alert('요청서 정보를 찾을 수 없습니다.'); history.back();</script>");
       return;
   }

   boolean isClient = myId.equals(req.getMemberId());
   if (isClient) mgr.notifyContractEnded(myId);                      // 계약 종료일이 지났으면 완료 확인 알림 (한 번만)

   String ls = link.getStatus();
   String rs2 = req.getStatus();
   boolean isAcc = "ACCEPTED".equals(ls);
   boolean isMatched = isAcc && "MATCHED".equals(rs2);
   boolean isDone = isAcc && "DONE".equals(rs2);
   boolean isCanceled = isAcc && "CANCELED".equals(rs2);
   boolean hasReview = isAcc && req.getRating() > 0;
   boolean offered = link.getOfferStart() != null;                      // 제안서가 오간 연결인지
   boolean disclosed = MatchMgr.isDisclosed(ls, rs2);
   boolean ended = MatchMgr.isEnded(ls, rs2, hasReview);
   boolean offerOpen = "OFFERED".equals(ls) && "RECRUIT".equals(rs2);
   int stage = MatchMgr.stage(ls, rs2, hasReview, offered);
   String statusLabel = MatchMgr.statusLabel(ls, rs2, hasReview);

   /* 상대 정보 — 확정되기 전에는 이름만 가려서 보이고 연락처·주소는 아예 읽지 않는다 */
   String partnerId = isClient ? link.getCaregiverId() : req.getMemberId();
   String partnerName = link.getCaregiverName();                         // 확정 전이면 이미 가려져 있다
   String partnerInitial = (partnerName != null && partnerName.length() > 0) ? partnerName.substring(0, 1) : "상";
   String partnerPhone = "-";
   String partnerAddr = "-";
   if (disclosed) {
       MemberBean partner = mgr.getMember(partnerId);
       if (partner != null) {
           partnerPhone = partner.getPhone() == null ? "-" : partner.getPhone();
           partnerAddr = (partner.getAddr1() == null ? "" : partner.getAddr1()) + " " + (partner.getAddr2() == null ? "" : partner.getAddr2());
       }
   }

   Vector<String> helpList = mgr.listHelpOptions(req.getRequestNo());
   StringBuilder helpStr = new StringBuilder();
   for (int i = 0; i < helpList.size(); i++) {
       if (i > 0) helpStr.append(", ");
       helpStr.append(helpList.get(i));
   }

   /* 조건 — 제안이 오갔으면 제안서의 기간·금액, 아직이면 요청서의 것 */
   String termStart = offered ? ymd(link.getOfferStart()) : ymd(req.getStartDate());
   String termEnd = offered ? ymd(link.getOfferEnd()) : ymd(req.getEndDate());
   int termPay = offered ? link.getOfferPay() : req.getPay();
   String termTitle = isAcc && !isCanceled ? "care.matchdetail.terms.acc" : isCanceled ? "care.matchdetail.terms.canceled" : offerOpen ? "care.matchdetail.terms.offer" : offered ? "care.matchdetail.terms.offered" : "care.matchdetail.terms.request";   // 문구 이름

   String contractEnd = isAcc ? termEnd : "";
   String today = java.time.LocalDate.now().toString();
   boolean contractOver = isMatched && contractEnd.length() >= 10 && contractEnd.compareTo(today) < 0;   // 돌봄 기간이 끝났다
   boolean canDone = isMatched && isClient && mgr.canComplete(req.getRequestNo());
   boolean canCancel = isMatched && mgr.canCancel(req.getRequestNo());

   boolean caregiverSent = true;
   if (offerOpen) caregiverSent = link.getCaregiverId().equals(mgr.getOfferer(linkNo));
   %>


<% PageText pageTxt = new PageText("care/matchdetail", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px;display:flex;gap:24px;align-items:flex-start}
.detail-col{flex:1;min-width:0}
.side-col{width:320px;flex:none;position:sticky;top:98px}
.state{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px 26px;
  margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.steps{display:flex;align-items:center;margin:4px 0 0}
.steps .s{flex:1;text-align:center;position:relative}
.steps .s .dot{width:28px;height:28px;border-radius:50%;margin:0 auto 8px;background:#e8eeec;
  color:#9ba7a4;display:grid;place-items:center;font-size:13px;font-weight:800;position:relative;z-index:2}
.steps .s.done .dot{background:var(--mint);color:#fff}
.steps .s.now .dot{background:var(--mint-dark);color:#fff;box-shadow:0 0 0 5px var(--mint-soft)}
.steps .s.stop .dot{background:var(--danger);color:#fff;box-shadow:0 0 0 5px #fee2e2}
.steps .s b{font-size:13px;color:#9ba7a4;display:block}
.steps .s.done b,.steps .s.now b,.steps .s.stop b{color:var(--text)}
.steps .s:before{content:'';position:absolute;top:14px;left:-50%;width:100%;height:2px;background:#e8eeec;z-index:1}
.steps .s:first-child:before{display:none}
.steps .s.done:before,.steps .s.now:before,.steps .s.stop:before{background:var(--mint)}
.blk{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px 26px;
  margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.blk h2{margin:0 0 14px;font-size:16px}
.dl{display:grid;grid-template-columns:120px 1fr;gap:10px 14px;font-size:14px;margin:0}
.dl dt{color:var(--sub)}
.dl dd{margin:0}
.open-box{background:var(--mint-soft);border-radius:var(--r-sm);padding:14px 16px;margin-bottom:16px;
  font-size:13px;color:#2c7d70;line-height:1.7}
.who{display:flex;gap:14px;align-items:center;margin-bottom:16px}
.who .av{width:56px;height:56px;border-radius:16px;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:19px;font-weight:800;flex:none}
.who b{font-size:17px;display:block;margin-bottom:3px}
.who small{font-size:13px;color:var(--sub)}
.act{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px;margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.act h3{margin:0 0 14px;font-size:15px}
.act .btn{width:100%;margin-bottom:8px}
.act .btn:last-child{margin-bottom:0}
.stars{display:flex;gap:5px;font-size:26px;color:#e0e6e4;cursor:pointer}
.stars span.on{color:#f0b429}

/* 취소 모달 */
.modal-dim{position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.5);display:none;place-items:center;z-index:999}
.modal-box{background:#fff;border-radius:var(--r-md);width:450px;padding:24px;box-shadow:0 10px 25px rgba(0,0,0,0.15)}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">매칭 대화방 &nbsp;›&nbsp; <b>매칭 상세</b></div>
    <h1><%= pageTxt.text("care.matchdetail.head.title") %></h1>
    <p><%= disclosed ? pageTxt.text("care.matchdetail.head.desc.open") : pageTxt.text("care.matchdetail.head.desc.closed") %></p>
  </div>
</section>

<%
   /* 처리 파일(matchProc · reviewProc)이 돌려보낸 결과 안내 */
   String flash = request.getParameter("msg");
   String ferr  = request.getParameter("err");
   String flashTx = null;
   boolean flashBad = false;
   if      ("accepted".equals(flash)) flashTx = "제안을 수락해 매칭이 확정되었습니다.";
   else if ("cancel".equals(flash))   flashTx = "매칭이 취소되었습니다.";
   else if ("done".equals(flash))     flashTx = "돌봄 완료 처리가 되었습니다. 돌보미 후기를 남겨 주세요.";
   else if ("reviewed".equals(flash)) flashTx = "후기가 등록되었습니다.";
   else if ("reason".equals(ferr))    { flashTx = "취소 사유를 꼭 적어 주세요.";                   flashBad = true; }
   else if ("cancel".equals(ferr))    { flashTx = "취소하지 못했습니다. 이미 처리된 매칭일 수 있습니다."; flashBad = true; }
   else if ("cancelLate".equals(ferr)) { flashTx = "돌봄 기간(계약 종료일)이 지나 취소할 수 없습니다. 보호자가 돌봄 완료로 마무리해 주세요."; flashBad = true; }
   else if ("done".equals(ferr))      { flashTx = "완료 처리하지 못했습니다. 보호자만, 확정된 매칭에서만 할 수 있습니다."; flashBad = true; }
   else if ("doneEarly".equals(ferr)) { flashTx = "돌봄 기간(계약 종료일)이 지난 뒤에 완료할 수 있습니다."; flashBad = true; }
   else if ("review".equals(ferr))    { flashTx = "평점(1~5점)과 후기 내용을 모두 바르게 입력해 주세요."; flashBad = true; }
   else if ("reviewdone".equals(ferr)) { flashTx = "이미 후기를 남긴 매칭입니다. 후기는 한 번만 쓸 수 있습니다."; flashBad = true; }
   else if ("reviewfail".equals(ferr)) { flashTx = "후기를 저장하지 못했습니다. 완료된 매칭에는 한 번만 쓸 수 있습니다."; flashBad = true; }
   if (flashTx != null) {
%>
<div style="width:1200px;margin:20px auto 0">
  <div class="notice-line" style="margin-bottom:0<%= flashBad ? ";background:#fff;border:1px solid var(--danger);color:var(--danger)" : "" %>"><%=flashTx%></div>
</div>
<% } %>
<%
   /* CGV-07 : 돌보미 쪽에서 매칭이 확정되면 모집 중인 내 구직 공고를 마감할지 고르게 한다.
      "계속 모집" 을 누르면 이번 접속에서는 다시 묻지 않는다 */
   if ("1".equals(request.getParameter("keep"))) session.setAttribute("keepPost", "Y");
   JobPostBean closeAsk = null;
   if (!isClient && isMatched && !"Y".equals((String) session.getAttribute("keepPost"))) {
       for (JobPostBean jp : new JobMgr().listByCaregiver(myId)) if ("OPEN".equals(jp.getStatus())) closeAsk = jp;
   }
   boolean postClosed = "pclose".equals(request.getParameter("msg"));
   if (closeAsk != null || postClosed) {
%>
<div style="width:1200px;margin:20px auto 0">
<%   if (closeAsk != null) { %>
  <div class="notice-line" style="margin-bottom:0;justify-content:space-between">
    <span><%= pageTxt.text("care.matchdetail.askclose") %></span>
    <span style="display:flex;gap:8px;align-items:center">
      <form method="post" action="<%=request.getContextPath()%>/care/jobProc.jsp" style="margin:0">
        <input type="hidden" name="act" value="close">
        <input type="hidden" name="post_no" value="<%=closeAsk.getPostNo()%>">
        <input type="hidden" name="next" value="match">
        <input type="hidden" name="link_no" value="<%=linkNo%>">
        <button type="submit" class="btn btn-primary btn-sm">공고 마감</button>
      </form>
      <a class="btn btn-ghost btn-sm" href="?link_no=<%=linkNo%>&keep=1">계속 모집</a>
    </span>
  </div>
<%   } else { %>
  <div class="notice-line" style="margin-bottom:0">구직 공고를 마감했습니다.</div>
<%   } %>
</div>
<% } %>
<%
   /* 5단계 표시 — 멈춘 자리에는 빨간 점으로 거절·종료·취소를 알린다 */
   String[] stepName = { "문의", "제안", "진행 중", "완료", "후기" };
   String stopWord = null;
   if ("REJECTED".equals(ls))                                stopWord = "거절됨";
   else if ("CLOSED".equals(ls) || (ended && !isAcc))        stopWord = "종료됨";
   else if (isCanceled)                                      stopWord = "취소됨";
   if (stopWord != null) stepName[stage - 1] = stopWord;
%>

<main>
  <div class="detail-col">
    <div class="state">
      <div class="steps">
<% for (int i = 1; i <= 5; i++) {
       String cls = "";
       if (i < stage) cls = "done";
       else if (i == stage) cls = (stopWord != null) ? "stop" : (stage == 5 ? "now done" : "now");
%>
        <div class="s <%=cls%>"><span class="dot"><%=i%></span><b><%=stepName[i - 1]%></b></div>
<% } %>
      </div>
    </div>

<% if (isCanceled) { %>
    <div class="blk" style="border-color:#fca5a5; background:#fff5f5;">
      <h2 style="color:var(--danger)"><%= pageTxt.text("care.matchdetail.canceled.title") %></h2>
      <p style="font-size:14px; margin:0 0 6px;"><b>취소 사유:</b> <%= h(req.getCancelReason()) %></p>
      <small style="color:var(--sub)"><%= pageTxt.text("care.matchdetail.canceled.desc") %></small>
    </div>
<% } else if ("REJECTED".equals(ls)) { %>
    <div class="blk" style="border-color:#fca5a5; background:#fff5f5;">
      <h2 style="color:var(--danger)"><%= pageTxt.text("care.matchdetail.rejected.title") %></h2>
      <small style="color:var(--sub)"><%= pageTxt.text("care.matchdetail.rejected.desc") %></small>
    </div>
<% } else if (stopWord != null) { %>
    <div class="blk" style="background:var(--bg);">
      <h2><%= pageTxt.text("care.matchdetail.stopped.title") %></h2>
      <small style="color:var(--sub)"><%= pageTxt.text("care.matchdetail.stopped.desc") %></small>
    </div>
<% } %>

<% if (offerOpen) { %>
    <div class="blk" style="border-color:#bfe4dc; background:var(--mint-soft);">
      <h2 style="color:var(--mint-dark)"><%= caregiverSent ? pageTxt.text("care.matchdetail.offer.title.offer") : pageTxt.text("care.matchdetail.offer.title.request") %></h2>
      <p style="font-size:14px; margin:0 0 6px; line-height:1.7">
<%   boolean iAmReceiver = mgr.isOfferReceiver(linkNo, myId); %>
        <%= iAmReceiver ? (caregiverSent ? pageTxt.text("care.matchdetail.offer.recv.offer") : pageTxt.text("care.matchdetail.offer.recv.request"))
                        : (caregiverSent ? pageTxt.text("care.matchdetail.offer.send.offer") : pageTxt.text("care.matchdetail.offer.send.request")) %>
      </p>
<%   if (link.getOfferMsg() != null && !"".equals(link.getOfferMsg())) { %>
      <p style="font-size:13px; margin:8px 0 0; color:#555; white-space:pre-wrap"><%= h(link.getOfferMsg()) %></p>
<%   } %>
    </div>
<% } %>

    <div class="blk">
      <h2><%= isClient ? pageTxt.text("care.matchdetail.partner.title.care") : pageTxt.text("care.matchdetail.partner.title.guard") %></h2>
<% if (disclosed) { %>
      <div class="open-box">
        <%= pageTxt.text("care.matchdetail.partner.open") %>
      </div>
<% } else { %>
      <div class="open-box" style="background:var(--bg);color:var(--sub)">
        <%= pageTxt.text("care.matchdetail.partner.closed") %>
      </div>
<% } %>
      <div class="who">
        <span class="av"><%= h(partnerInitial) %></span>
        <span>
          <b><%= h(partnerName) %> <%= isClient ? "돌보미" : "보호자" %></b>
          <small><%= isClient ? "전문 돌보미 회원" : "돌봄 요청 보호자" %></small>
        </span>
      </div>
<% if (disclosed) { %>
      <dl class="dl">
        <dt>연락처</dt><dd><b><%= h(partnerPhone) %></b></dd>
        <dt><%= isClient ? "돌보미 주소" : "방문 주소" %></dt><dd><%= h(partnerAddr) %></dd>
      </dl>
<% } else if (!isClient) { %>
      <dl class="dl">
        <dt>지역</dt><dd><%= h(req.getGu()) %><%= (req.getDong() != null && !"".equals(req.getDong())) ? " " + h(req.getDong()) : "" %></dd>
      </dl>
<% } %>
    </div>

    <div class="blk">
      <h2><%= pageTxt.text(termTitle) %></h2>
      <dl class="dl">
        <dt>대상</dt>
        <dd><%= getTargetLabel(req.getTargetType(), req.getTargetEtc()) %><%
            String tAge = (req.getAgeRange() != null && !"".equals(req.getAgeRange())) ? h(req.getAgeRange()) : "";
            String tGen = getGenderLabel(req.getTargetGender());
            if (tAge.length() > 0 || tGen.length() > 0) out.print(" (" + tAge + (tAge.length() > 0 && tGen.length() > 0 ? ", " : "") + tGen + ")");
        %></dd>
        <dt>기간</dt>
        <dd><%= termStart %><%= termEnd.length() > 0 ? " ~ " + termEnd : " 부터" %> (<%= getCareTypeLabel(req.getCareType(), req.getCareTypeEtc()) %>)</dd>
        <dt>요일·시각</dt>
        <dd><%= getDayBitLabel(req.getDayBit()) %> &nbsp; <%= hm(req.getStartTime()) %> ~ <%= hm(req.getEndTime()) %></dd>
        <dt>하는 일</dt>
        <dd><%= helpStr.length() > 0 ? h(helpStr.toString()) : "협의된 돌봄 업무" %></dd>
        <dt>시간당 금액</dt>
        <dd><b style="color:var(--mint-dark)"><%= termPay > 0 ? String.format("%,d", termPay) + "원" : "금액 협의" %></b>
<% if (offered && req.getPay() != termPay) { %>
          <span style="color:#9ba7a4;font-size:12px">· 요청서 희망 금액 <%= req.getPay() > 0 ? String.format("%,d", req.getPay()) + "원" : "협의" %></span>
<% } %></dd>
<% if (isAcc) { %>
        <dt>확정일시</dt>
        <dd><%= req.getMatchedDate() != null ? ymd(req.getMatchedDate()) : "-" %></dd>
<% } %>
        <dt>상황 설명</dt>
        <dd style="white-space:pre-wrap;line-height:1.6"><%= (req.getSituation() != null && !"".equals(req.getSituation().trim())) ? h(req.getSituation()) : "<span style=\"color:#9ba7a4\">없음</span>" %></dd>
      </dl>
    </div>

<% if (isAcc) { %>
    <div class="blk">
      <h2><%= pageTxt.text("care.matchdetail.review.title") %></h2>
      <% if (hasReview) { %>
        <p style="font-size:14px; margin:0 0 10px;"><b><%= isClient ? "작성한 평점" : "받은 평점" %>:</b> ⭐ <%= req.getRating() %> / 5점</p>
        <p style="font-size:14px; color:#444; line-height:1.6; background:var(--bg); padding:14px 16px; border-radius:var(--r-sm); margin:0 0 8px; white-space:pre-wrap"><%= h(req.getReview()) %></p>
        <small style="color:var(--sub)">작성일시: <%= req.getReviewDate() %></small>
      <% } else if (isDone && isClient) { %>
        <p style="font-size:13px;color:var(--sub);margin:0 0 14px">
          <%= pageTxt.text("care.matchdetail.review.done") %></p>
        <form method="post" action="<%=request.getContextPath()%>/care/reviewProc.jsp">
          <input type="hidden" name="link_no" value="<%=linkNo%>">
          <div class="field" style="margin-bottom:14px;">
            <label style="font-size:14px; font-weight:700; display:block; margin-bottom:6px;">평점</label>
            <div class="stars" id="st">
              <span data-v="1" class="on">★</span><span data-v="2" class="on">★</span><span data-v="3" class="on">★</span>
              <span data-v="4" class="on">★</span><span data-v="5" class="on">★</span>
            </div>
            <input type="hidden" name="rating" id="starv" value="5">
          </div>
          <div class="field" style="margin-bottom:14px;">
            <label style="font-size:14px; font-weight:700; display:block; margin-bottom:6px;">후기 내용</label>
            <textarea name="review" rows="4" style="width:100%; border:1px solid var(--line); border-radius:var(--r-sm); padding:10px; outline:0;" placeholder="어떤 점이 좋았는지 적어 주시면 다른 분들에게 도움이 됩니다." required></textarea>
          </div>
          <button type="submit" class="btn btn-primary">후기 등록 완료</button>
        </form>
      <% } else { %>
        <%-- 후기는 요청서를 쓴 보호자만 쓴다. 돌보미 쪽에서는 별점을 고를 수 없고 버튼도 눌리지 않는다 --%>
        <p style="font-size:13px;color:var(--sub);margin:0 0 14px">
          <%= isCanceled ? pageTxt.text("care.matchdetail.review.canceled")
              : isClient ? pageTxt.text("care.matchdetail.review.wait")
                         : pageTxt.text("care.matchdetail.review.careonly") %></p>
        <div class="field">
          <div class="stars" style="opacity:0.5; cursor:default;">
            <span>★</span><span>★</span><span>★</span><span>★</span><span>★</span>
          </div>
        </div>
        <button type="button" class="btn btn-primary" style="margin-top:14px;" disabled><%= isClient ? "돌봄이 끝난 뒤에 쓰실 수 있습니다" : "보호자만 작성할 수 있습니다" %></button>
      <% } %>
    </div>
<% } %>
  </div>

  <div class="side-col">
    <div class="act">
      <h3><%= pageTxt.text("care.matchdetail.act.title") %> <span class="badge <%= ended ? "b-gray" : isAcc ? "b-mint" : "b-yellow" %>" style="margin-left:6px"><%=statusLabel%></span></h3>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%=linkNo%>"><%= ended ? "대화 내용 보기" : "대화방 열기" %></a>

      <% if (isMatched && isClient) { %>
        <% if (canDone) { %>
        <form method="post" action="<%=request.getContextPath()%>/care/matchProc.jsp" style="margin:0">
          <input type="hidden" name="link_no" value="<%=linkNo%>">
          <input type="hidden" name="act" value="done">
          <button type="submit" class="btn btn-primary" style="width:100%" onclick="return confirm('돌봄 기간이 종료되어 돌봄 완료로 변경하시겠습니까?');">돌봄 완료로 바꾸기</button>
        </form>
        <% } else { %>
        <button type="button" class="btn btn-primary" disabled>돌봄 완료로 바꾸기</button>
        <% } %>
      <% } %>

      <% if (canCancel) { %>
        <button type="button" class="btn btn-ghost" style="color:var(--danger)" onclick="openCancelModal()">매칭 취소</button>
      <% } %>

<% if (isMatched) { %>
      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:12px 0 0">
<%   if (contractOver) { %>
        <b style="color:var(--mint-dark)"><%= pageTxt.text("care.matchdetail.act.over.head", "{d}", h(contractEnd)) %></b>
        <%= isClient ? pageTxt.text("care.matchdetail.act.over.guard") : pageTxt.text("care.matchdetail.act.over.care") %>
        <%= pageTxt.text("care.matchdetail.act.over.tail") %>
<%   } else { %>
        <%= pageTxt.text("care.matchdetail.act.ing", "{d}", h(contractEnd.length() > 0 ? contractEnd + "까지" : "종료일 없음")) %>
<%   } %>
      </p>
<% } %>
    </div>

    <%-- 신고는 보호자만 할 수 있다. 돌보미가 신고하면 관리자의 경고 알림이 자기 자신에게 간다 --%>
    <% if (isClient) { %>
    <div class="act">
      <h3><%= pageTxt.text("care.matchdetail.report.title") %></h3>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/report.jsp?type=LINK&no=<%=linkNo%>">신고하기</a>
      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:10px 0 0">
        <%= pageTxt.text("care.matchdetail.report.note") %>
      </p>
    </div>
    <% } %>
  </div>
</main>

<% if (canCancel) { %>
<!-- 취소 사유 모달 (MAT-11 필수) -->
<div class="modal-dim" id="cancelModal">
  <div class="modal-box">
    <h3 style="margin:0 0 10px; color:var(--danger); font-size:16px;"><%= pageTxt.text("care.matchdetail.modal.title") %></h3>
    <p style="font-size:13px; color:var(--sub); margin:0 0 14px; line-height:1.5;">
      <%= pageTxt.text("care.matchdetail.modal.desc") %>
    </p>
    <form method="post" action="<%=request.getContextPath()%>/care/matchProc.jsp">
      <input type="hidden" name="link_no" value="<%=linkNo%>">
      <input type="hidden" name="act" value="cancel">
      <textarea name="cancel_reason" rows="3" maxlength="200" style="width:100%; border:1px solid #fecaca; border-radius:var(--r-sm); padding:10px; outline:0; margin-bottom:12px;" placeholder="취소 사유를 자세히 적어주세요." required></textarea>
      <div style="display:flex; justify-content:flex-end; gap:8px;">
        <button type="button" class="btn btn-ghost" onclick="closeCancelModal()">닫기</button>
        <button type="submit" class="btn btn-primary" style="background:var(--danger); border-color:var(--danger);">매칭 취소 확정</button>
      </div>
    </form>
  </div>
</div>
<% } %>

<script>
var starSpans = document.querySelectorAll('#st span');
if (starSpans.length > 0) {
  starSpans.forEach(function(s){
    s.addEventListener('click', function(){
      var v = +this.dataset.v;
      document.getElementById('starv').value = v;
      starSpans.forEach(function(x){
        x.classList.toggle('on', +x.dataset.v <= v);
      });
    });
  });
}

function openCancelModal() {
  document.getElementById('cancelModal').style.display = 'grid';
}
function closeCancelModal() {
  document.getElementById('cancelModal').style.display = 'none';
}
</script>

<%@ include file="/inc/bottom.jsp" %>
