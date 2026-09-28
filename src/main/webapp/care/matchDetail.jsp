<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 8 · 매칭 상세   담당 : 케어 ②
   기능 : MAT-07 ~ MAT-12, STA-01, STA-02 / 테이블 : care_link, care_request, caregiver
   ── 확정된 뒤에만 들어오는 화면이다. 여기서부터 실명과 연락처가 보인다.
   ── 상태 : MATCHED(진행 중) → DONE(완료) → 후기 작성 / 중간에 CANCEL */
request.setAttribute("menu",  "care");
request.setAttribute("title", "매칭 상세");
int linkNo = 0;
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e2) {}
/* TODO (케어 ②)
   MatchMgr mgr = new MatchMgr();
   CareLinkBean link = mgr.getLink(linkNo);
   if (!mgr.isMember(linkNo, idKey)) { 접근 차단 } */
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
        <div class="s now"><span class="dot">3</span><b>진행 중</b></div>
        <div class="s"><span class="dot">4</span><b>완료</b></div>
        <div class="s"><span class="dot">5</span><b>후기</b></div>
      </div>
    </div>

    <div class="blk">
      <h2>상대방 정보</h2>
      <div class="open-box">
        매칭이 확정되어 실명과 연락처가 공개되었습니다. 이 정보는 이 매칭에만 쓰시고 다른 곳에 옮기지 말아 주세요.
      </div>
      <div class="who">
        <span class="av">김</span>
        <span><b>김영순 돌보미</b><small>여성 · 54세 · 요양보호사 · 경력 5년</small></span>
      </div>
      <dl class="dl">
        <dt>연락처</dt><dd><b>010-2345-6789</b></dd>
        <dt>방문 주소</dt><dd>부산광역시 해운대구 좌동순환로 123, 4동 502호</dd>
      </dl>
    </div>

    <div class="blk">
      <h2>확정된 조건</h2>
      <dl class="dl">
        <dt>대상</dt><dd>어르신 (78세, 어머니)</dd>
        <dt>기간</dt><dd>2026-10-01 ~ 2026-12-31 (정기)</dd>
        <dt>요일·시각</dt><dd>월 · 수 · 금 &nbsp; 09:00 ~ 14:00 (하루 5시간)</dd>
        <dt>하는 일</dt><dd>식사 보조, 병원 동행, 투약 확인, 말벗·산책, 이동 보조</dd>
        <dt>시간당 금액</dt><dd><b>15,000원</b></dd>
        <dt>확정일</dt><dd>2026-09-21</dd>
      </dl>
    </div>

    <div class="blk">
      <h2>후기 남기기</h2>
      <p style="font-size:13px;color:var(--sub);margin:0 0 14px">
        돌봄이 끝난 뒤에 쓰실 수 있습니다. 후기는 상대방의 평점에 반영됩니다.</p>
      <form method="post" action="<%=request.getContextPath()%>/care/reviewProc.jsp">
        <input type="hidden" name="link_no" value="<%=linkNo%>">
        <div class="field">
          <label>평점</label>
          <div class="stars" id="st">
            <span data-v="1">★</span><span data-v="2">★</span><span data-v="3">★</span>
            <span data-v="4">★</span><span data-v="5">★</span>
          </div>
          <input type="hidden" name="star" id="starv" value="0">
        </div>
        <div class="field">
          <label>후기 내용</label>
          <textarea name="review" rows="4" placeholder="어떤 점이 좋았는지 적어 주시면 다른 분들에게 도움이 됩니다."></textarea>
        </div>
        <button type="submit" class="btn btn-primary" disabled>돌봄이 끝난 뒤에 쓰실 수 있습니다</button>
      </form>
    </div>
  </div>

  <div class="side-col">
    <div class="act">
      <h3>이 매칭 관리</h3>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%=linkNo%>">대화방 열기</a>
      <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/matchProc.jsp?link_no=<%=linkNo%>&act=done">돌봄 완료로 바꾸기</a>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/matchProc.jsp?link_no=<%=linkNo%>&act=cancel"
         style="color:var(--danger)">매칭 취소</a>
      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:12px 0 0">
        완료로 바꾸면 양쪽 모두 후기를 쓸 수 있고, 돌보미의 상황 경험 횟수가 1 올라갑니다.
      </p>
    </div>
    <div class="act">
      <h3>문제가 있나요</h3>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/report.jsp?type=LINK&no=<%=linkNo%>">신고하기</a>
      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:10px 0 0">
        신고는 관리자만 확인하며, 상대방에게 알려지지 않습니다.</p>
    </div>
  </div>
</main>

<script>
document.querySelectorAll('#st span').forEach(function(s){
  s.addEventListener('click', function(){
    var v = +this.dataset.v;
    document.getElementById('starv').value = v;
    document.querySelectorAll('#st span').forEach(function(x){
      x.classList.toggle('on', +x.dataset.v <= v);
    });
  });
});
</script>

<%@ include file="/inc/bottom.jsp" %>
