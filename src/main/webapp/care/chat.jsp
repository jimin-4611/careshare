<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 · 대화방      담당 : 케어 ②
   기능 : MAT-06, MAT-16
   테이블 : care_link, chat_message
   ── 연결 1개 = 요청서 1개 + 돌보미 1명. 문의로 시작하든 제안으로 시작하든 같은 행을 쓴다.
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "care");
request.setAttribute("title", "대화방");

if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}
int linkNo = 0;
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e2) {}

/* TODO (케어 ②)
   ChatMgr mgr = new ChatMgr();
   CareLinkBean link = mgr.getLink(linkNo);
   if (!mgr.isMember(linkNo, idKey)) { 접근 차단 }      // 당사자만 들어올 수 있다
   Vector<ChatMessageBean> msgs = mgr.listMessage(linkNo);
   mgr.readAll(linkNo, idKey);                          // 읽음 처리
   Vector<CareLinkBean> myLinks = mgr.listMyLink(idKey);   // 왼쪽 대화 목록
*/
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:26px 0 60px;display:flex;gap:20px;align-items:flex-start}
.room-list{width:288px;flex:none;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.room-list h2{margin:0;padding:16px 18px;font-size:15px;border-bottom:1px solid var(--line)}
.room{display:flex;gap:11px;padding:14px 16px;border-bottom:1px solid #f0f4f3;cursor:pointer}
.room:last-child{border-bottom:0}
.room:hover{background:#fbfdfc}
.room.on{background:var(--mint-soft)}
.room .av{width:40px;height:40px;border-radius:50%;flex:none;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:14px;font-weight:800}
.room .rt{flex:1;min-width:0}
.room .rt b{font-size:14px;display:block}
.room .rt small{font-size:12px;color:#8a9694;display:block;margin-top:3px;
  white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.room .rn{font-size:11px;color:#9ba7a4;flex:none}
.room-main{flex:1;min-width:0;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);
  display:flex;flex-direction:column;height:640px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.rm-head{padding:15px 20px;border-bottom:1px solid var(--line);display:flex;align-items:center;gap:11px}
.rm-head b{font-size:16px}
.rm-head .st{margin-left:auto}
.rm-sub{padding:11px 20px;background:var(--bg);font-size:13px;color:var(--sub);
  border-bottom:1px solid var(--line)}
.rm-sub b{color:var(--text)}
.msgs{flex:1;overflow-y:auto;padding:20px;display:flex;flex-direction:column;gap:12px}
.msg{max-width:62%;display:flex;flex-direction:column;gap:4px}
.msg .bub{padding:11px 15px;border-radius:16px;font-size:14px;line-height:1.65}
.msg .tm{font-size:11px;color:#9ba7a4}
.msg.me{align-self:flex-end;align-items:flex-end}
.msg.me .bub{background:var(--mint);color:#fff;border-bottom-right-radius:5px}
.msg.you{align-self:flex-start}
.msg.you .bub{background:#f0f4f3;color:var(--text);border-bottom-left-radius:5px}
.sys{align-self:center;font-size:12px;color:#8a9694;background:var(--bg);
  padding:7px 14px;border-radius:var(--r-pill)}
/* 제안 카드 — 연결 안에서 제안이 오가면 말풍선 대신 이 카드가 뜬다 */
.offer{align-self:flex-start;max-width:74%;border:1px solid #bfe4dc;background:var(--mint-soft);
  border-radius:16px;padding:16px 18px}
.offer h4{margin:0 0 10px;font-size:14px;color:var(--mint-dark)}
.offer dl{display:grid;grid-template-columns:76px 1fr;gap:6px 12px;font-size:13px;margin:0 0 12px}
.offer dt{color:#5a8a80}
.offer dd{margin:0;font-weight:700}
.offer .ob{display:flex;gap:8px}
.offer .btn-sm{flex:1}
.send{border-top:1px solid var(--line);padding:14px 16px;display:flex;gap:10px}
.send input{flex:1;height:46px;border:1px solid #dce9e5;border-radius:var(--r-sm);padding:0 14px;outline:0}
.send input:focus{border-color:var(--mint)}
.send .btn{height:46px}
.warn-line{font-size:12px;color:#b5613a;padding:0 20px 10px}
</style>

<main>
  <!-- 왼쪽 : 내 대화 목록 -->
  <div class="room-list">
    <h2>문의 중인 대화 <span style="color:#9ba7a4;font-weight:400">3 / 5</span></h2>
    <%-- TODO : for (CareLinkBean l : myLinks) { ... } --%>
    <div class="room on">
      <span class="av">김</span>
      <span class="rt"><b>김○○ 돌보미</b><small>네, 그 시간대 가능합니다.</small></span>
      <span class="rn">14:22</span>
    </div>
    <div class="room">
      <span class="av">박</span>
      <span class="rt"><b>박○○ 돌보미</b><small>제안을 보냈습니다.</small></span>
      <span class="rn">어제</span>
    </div>
    <div class="room">
      <span class="av">최</span>
      <span class="rt"><b>최○○ 돌보미</b><small>안녕하세요, 문의드립니다.</small></span>
      <span class="rn">09-19</span>
    </div>
  </div>

  <!-- 오른쪽 : 대화 -->
  <div class="room-main">
    <div class="rm-head">
      <span class="av" style="width:36px;height:36px;border-radius:50%;background:#dcf2ed;color:#237f72;display:grid;place-items:center;font-weight:800;font-size:13px">김</span>
      <b>김○○ 돌보미</b>
      <span class="st"><span class="badge b-yellow">제안됨</span></span>
    </div>

    <div class="rm-sub">
      요청서 <b>#128 · 어르신 · 해운대구 · 월수금 09:00~18:00</b>
      &nbsp;|&nbsp; 매칭 확정 전에는 실명과 연락처가 공개되지 않습니다
    </div>

    <div class="msgs" id="msgs">
      <div class="sys">2026년 9월 20일</div>

      <%-- TODO : for (ChatMessageBean m : msgs) { me = m.getSenderId().equals(idKey); } --%>
      <div class="msg me">
        <div class="bub">안녕하세요. 어머니 돌봄 때문에 문의드립니다. 월·수·금 오전부터 가능하실까요?</div>
        <div class="tm">14:05</div>
      </div>
      <div class="msg you">
        <div class="bub">네, 그 시간대 가능합니다. 병원 동행도 필요하신가요?</div>
        <div class="tm">14:18</div>
      </div>
      <div class="msg me">
        <div class="bub">네, 2주에 한 번 정도 정형외과에 모시고 가야 합니다.</div>
        <div class="tm">14:20</div>
      </div>
      <div class="msg you">
        <div class="bub">가능합니다. 조건을 정리해서 제안드릴게요.</div>
        <div class="tm">14:22</div>
      </div>

      <!-- 제안이 도착하면 -->
      <div class="offer">
        <h4>돌보미가 제안을 보냈습니다</h4>
        <dl>
          <dt>기간</dt><dd>2026-10-01 ~ 2026-12-31</dd>
          <dt>요일·시각</dt><dd>월 · 수 · 금 &nbsp; 09:00 ~ 14:00</dd>
          <dt>시간당 금액</dt><dd>15,000원</dd>
        </dl>
        <div class="ob">
          <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/matchProc.jsp?link_no=<%=linkNo%>&act=accept">수락하기</a>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/matchProc.jsp?link_no=<%=linkNo%>&act=reject">거절</a>
        </div>
      </div>
    </div>

    <div class="warn-line">수락하면 매칭이 확정되고, 같은 요청서의 다른 대화는 모두 종료됩니다.</div>

    <form class="send" method="post" action="<%=request.getContextPath()%>/care/chatProc.jsp">
      <input type="hidden" name="link_no" value="<%=linkNo%>">
      <input type="text" name="content" placeholder="메시지를 입력하세요" autocomplete="off">
      <button type="submit" class="btn btn-primary">보내기</button>
    </form>
  </div>
</main>

<script>
/* 스크롤을 항상 맨 아래로 */
var box = document.getElementById('msgs');
box.scrollTop = box.scrollHeight;

/* MAT-16 대화방 자동 확인 (선택 기능)
   일정 간격으로 새 메시지를 조회해 새로고침 없이 붙인다.
   구현하지 않을 경우 이 블록을 지운다. */
// setInterval(function(){ /* fetch chatList.jsp?link_no=... */ }, 5000);
</script>

<%@ include file="/inc/bottom.jsp" %>
