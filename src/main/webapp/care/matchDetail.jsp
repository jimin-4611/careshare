<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
  public String getTargetTypeLabel(String t) {
      if ("SENIOR".equals(t)) return "어르신";
      if ("DISABLED".equals(t)) return "장애인";
      if ("INFANT".equals(t)) return "영유아·아동";
      return (t != null) ? t : "기타";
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
%>
<%
/* 화면 8 · 매칭 상세   담당 : 케어 ②
   기능 : MAT-09 ~ MAT-13 / 테이블 : care_link, care_request, caregiver
   ── 확정된 뒤에만 들어오는 화면이다. 여기서부터 실명과 연락처가 보인다.
   ── 상태 : MATCHED(진행 중) → DONE(완료) → 후기 작성 / 중간에 CANCEL */
   request.setAttribute("menu",  "care");
   request.setAttribute("title", "매칭 상세");

   String myId = (String) session.getAttribute("idKey");
   if (myId == null) {
   	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
   	return;
   }

   int linkNo = 0;
   try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e2) {}

   /* TODO (케어 ②)
   MatchMgr mgr = new MatchMgr();
   CareLinkBean link = mgr.getLink(linkNo);
   if (!mgr.isMember(linkNo, idKey)) { 접근 차단 } */
   MatchMgr mgr = new MatchMgr();
   CareLinkBean link = mgr.getLink(linkNo);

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
   String partnerId = isClient ? req.getCaregiverId() : req.getMemberId();
   MemberBean partner = mgr.getMember(partnerId);

   Vector<String> helpList = mgr.listHelpOptions(req.getRequestNo());
   StringBuilder helpStr = new StringBuilder();
   for (int i = 0; i < helpList.size(); i++) {
       if (i > 0) helpStr.append(", ");
       helpStr.append(helpList.get(i));
   }

   String partnerName = (partner != null) ? partner.getName() : "상대방";
   String partnerInitial = (partnerName.length() > 0) ? partnerName.substring(0, 1) : "상";
   String partnerPhone = (partner != null) ? partner.getPhone() : "-";
   String partnerAddr = (partner != null) ? (partner.getAddr1() + " " + (partner.getAddr2() != null ? partner.getAddr2() : "")) : "-";

   String reqStatus = req.getStatus();
   boolean isMatched = "MATCHED".equals(reqStatus);
   boolean isDone = "DONE".equals(reqStatus);
   boolean isCanceled = "CANCELED".equals(reqStatus);
   boolean hasReview = (req.getRating() > 0);
   %>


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
.steps .s b{font-size:13px;color:#9ba7a4;display:block}
.steps .s.done b,.steps .s.now b{color:var(--text)}
.steps .s:before{content:'';position:absolute;top:14px;left:-50%;width:100%;height:2px;background:#e8eeec;z-index:1}
.steps .s:first-child:before{display:none}
.steps .s.done:before,.steps .s.now:before{background:var(--mint)}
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
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>매칭 상세</b></div>
    <h1>매칭 상세</h1>
    <p>매칭이 확정되어 서로의 실명과 연락처가 공개되었습니다.</p>
  </div>
</section>

<main>
  <div class="detail-col">
    <div class="state">
      <div class="steps">
        <div class="s done"><span class="dot">1</span><b>문의</b></div>
        <div class="s done"><span class="dot">2</span><b>제안</b></div>
        <div class="s <%= isMatched ? "now" : (isDone ? "done" : "") %>"><span class="dot">3</span><b>진행 중</b></div>
        <div class="s <%= isDone && !hasReview ? "now" : (hasReview ? "done" : "") %>"><span class="dot">4</span><b>완료</b></div>
        <div class="s <%= hasReview ? "now done" : "" %>"><span class="dot">5</span><b>후기</b></div>
      </div>
    </div>

    <% if (isCanceled) { %>
    <div class="blk" style="border-color:#fca5a5; background:#fff5f5;">
      <h2 style="color:var(--danger)">매칭 취소됨</h2>
      <p style="font-size:14px; margin:0 0 6px;"><b>취소 사유:</b> <%= req.getCancelReason() %></p>
      <small style="color:var(--sub)">확정된 매칭이 취소되면 신뢰 등급에 반영되며, 재모집은 새 요청서를 작성하셔야 합니다.</small>
    </div>
    <% } %>

    <div class="blk">
      <h2><%= isClient ? "돌보미 정보" : "보호자 정보" %></h2>
      <div class="open-box">
        매칭이 확정되어 실명과 연락처가 공개되었습니다. 이 정보는 이 매칭에만 쓰시고 다른 곳에 옮기지 말아 주세요.
      </div>
      <div class="who">
        <span class="av"><%= partnerInitial %></span>
        <span>
          <b><%= partnerName %> <%= isClient ? "돌보미" : "보호자" %></b>
          <small><%= isClient ? "전문 돌보미 회원" : "돌봄 요청 보호자" %></small>
        </span>
      </div>
      <dl class="dl">
        <dt>연락처</dt><dd><b><%= partnerPhone %></b></dd>
        <dt><%= isClient ? "방문 주소" : "보호자 주소" %></dt><dd><%= partnerAddr %></dd>
      </dl>
    </div>

    <div class="blk">
      <h2>확정된 조건</h2>
      <dl class="dl">
        <dt>대상</dt>
        <dd><%= getTargetTypeLabel(req.getTargetType()) %> (<%= req.getAgeRange() != null ? req.getAgeRange() : "" %><%= req.getTargetGender() != null ? ", " + req.getTargetGender() : "" %>)</dd>
        <dt>기간</dt>
        <dd><%= req.getStartDate() %> ~ <%= req.getEndDate() != null ? req.getEndDate() : req.getStartDate() %> (<%= "ONEDAY".equals(req.getCareType()) ? "하루" : "정기" %>)</dd>
        <dt>요일·시각</dt>
        <dd><%= getDayBitLabel(req.getDayBit()) %> &nbsp; <%= req.getStartTime() %> ~ <%= req.getEndTime() %></dd>
        <dt>하는 일</dt>
        <dd><%= helpStr.length() > 0 ? helpStr.toString() : "협의된 돌봄 업무" %></dd>
        <dt>시간당 금액</dt>
        <dd><b style="color:var(--mint-dark)"><%= String.format("%,d", req.getPay()) %>원</b></dd>
        <dt>확정일시</dt>
        <dd><%= req.getMatchedDate() != null ? req.getMatchedDate() : "-" %></dd>
      </dl>
    </div>

    <div class="blk">
      <h2>후기 남기기</h2>
      <% if (hasReview) { %>
        <p style="font-size:14px; margin:0 0 10px;"><b>작성한 평점:</b> ⭐ <%= req.getRating() %> / 5점</p>
        <p style="font-size:14px; color:#444; line-height:1.6; background:var(--bg); padding:14px 16px; border-radius:var(--r-sm); margin:0 0 8px;"><%= req.getReview() %></p>
        <small style="color:var(--sub)">작성일시: <%= req.getReviewDate() %></small>
      <% } else if (isDone && isClient) { %>
        <p style="font-size:13px;color:var(--sub);margin:0 0 14px">
          돌봄이 완료되었습니다. 상대방의 평점에 반영되는 솔직한 후기를 남겨주세요.</p>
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
        <p style="font-size:13px;color:var(--sub);margin:0 0 14px">
          돌봄이 끝난 뒤에 쓰실 수 있습니다. 후기는 상대방의 평점에 반영됩니다.</p>
        <div class="field">
          <div class="stars" style="opacity:0.5; cursor:default;">
            <span>★</span><span>★</span><span>★</span><span>★</span><span>★</span>
          </div>
        </div>
        <button type="button" class="btn btn-primary" style="margin-top:14px;" disabled>돌봄이 끝난 뒤에 쓰실 수 있습니다</button>
      <% } %>
    </div>
  </div>

  <div class="side-col">
    <div class="act">
      <h3>이 매칭 관리</h3>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%=linkNo%>">대화방 열기</a>

      <% if (isMatched && isClient) { %>
        <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/matchProc.jsp?link_no=<%=linkNo%>&act=done" onclick="return confirm('돌봄 기간이 종료되어 돌봄 완료로 변경하시겠습니까?');">돌봄 완료로 바꾸기</a>
      <% } %>

      <% if (isMatched) { %>
        <button type="button" class="btn btn-ghost" style="color:var(--danger)" onclick="openCancelModal()">매칭 취소</button>
      <% } %>

      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:12px 0 0">
        완료로 바꾸면 보호자가 후기를 쓸 수 있고, 돌보미의 상황 경험 횟수가 1 올라갑니다.
      </p>
    </div>

    <div class="act">
      <h3>문제가 있나요</h3>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/report.jsp?type=LINK&no=<%=linkNo%>">신고하기</a>
      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:10px 0 0">
        신고는 관리자만 확인하며, 상대방에게 알려지지 않습니다.
      </p>
    </div>
  </div>
</main>

<!-- 취소 사유 모달 (MAT-11 필수) -->
<div class="modal-dim" id="cancelModal">
  <div class="modal-box">
    <h3 style="margin:0 0 10px; color:var(--danger); font-size:16px;">매칭 취소</h3>
    <p style="font-size:13px; color:var(--sub); margin:0 0 14px; line-height:1.5;">
      확정 후 취소 시 매칭 신뢰 등급이 하향 조정될 수 있습니다. 취소 사유를 반드시 입력해 주세요.
    </p>
    <form method="post" action="<%=request.getContextPath()%>/care/matchProc.jsp">
      <input type="hidden" name="link_no" value="<%=linkNo%>">
      <input type="hidden" name="act" value="cancel">
      <textarea name="cancel_reason" rows="3" style="width:100%; border:1px solid #fecaca; border-radius:var(--r-sm); padding:10px; outline:0; margin-bottom:12px;" placeholder="취소 사유를 자세히 적어주세요." required></textarea>
      <div style="display:flex; justify-content:flex-end; gap:8px;">
        <button type="button" class="btn btn-ghost" onclick="closeCancelModal()">닫기</button>
        <button type="submit" class="btn btn-primary" style="background:var(--danger); border-color:var(--danger);">매칭 취소 확정</button>
      </div>
    </form>
  </div>
</div>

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