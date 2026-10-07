<%@ page contentType="text/html; charset=UTF-8" %>
<%
/* 화면 2-2 · 회원가입   담당 : 케어 ① (팀장)
   기능 : MEM-01 ~ MEM-03, MEM-06(돌봄 대상) / 테이블 : member, member_option, zipcode
   ── 회원 유형을 먼저 고르고, 유형에 따라 아래 항목이 달라진다.
   ── 주소는 zipcode 테이블을 area3 LIKE 로 찾는다(수업 ch14 방식). 외부 API 를 쓰지 않는다. */
request.setAttribute("menu",  "");
request.setAttribute("title", "회원가입");
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:560px;margin:0 auto;padding:40px 0 100px}
.card2{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:30px 32px;
  margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.card2 h2{margin:0 0 4px;font-size:17px}
.card2 .sh{margin:0 0 20px;font-size:13px;color:var(--sub)}
.type-pick{display:flex;gap:10px}
.type-pick label{flex:1;position:relative}
.type-pick input{position:absolute;opacity:0;width:0}
.type-pick span{display:block;border:1px solid #dce9e5;border-radius:var(--r-md);padding:18px 10px;
  text-align:center;cursor:pointer;background:#fff}
.type-pick span b{display:block;font-size:15px;margin-bottom:5px}
.type-pick span small{font-size:12px;color:#8a9694;line-height:1.5;display:block}
.type-pick input:checked + span{border-color:var(--mint);background:var(--mint-soft)}
.type-pick input:checked + span b{color:var(--mint-dark)}
.row{display:flex;gap:10px}
.row .field{flex:1}
.inline{display:flex;gap:8px}
.inline input{flex:1}
.inline .btn{flex:none;height:46px}
.chk-msg{font-size:12px;margin-top:6px;display:none}
.chk-msg.ok{color:var(--mint-dark);display:block}
.chk-msg.no{color:var(--danger);display:block}
.only{display:none}
.agree{display:flex;gap:9px;align-items:flex-start;font-size:13px;color:#5b6b68;line-height:1.7}
.agree input{margin-top:3px}
/* 돌봄 대상을 하나도 안 골랐을 때 고르는 칸들을 주황 테두리로 (10월 7일 추가) */
.choice-grid.bad label > span{border-color:#e0684f;box-shadow:0 0 0 3px rgba(224,104,79,.12)}
</style>

<% if ("dup".equals(request.getParameter("err"))) { %>
<script>alert('이미 쓰고 있는 아이디입니다.');</script>
<% } %>

<%
/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 7일 수정).
     이 화면은 로그인한 관리자가 메뉴로 들어올 수 없으므로 화면 위 "문구 고치기" 대신
     관리자 화면의 "문구 수정" 탭에서 고친다. 입력칸 이름·버튼·오류 메시지는 코드에 둔다. */
careshare.common.PageText pageTxt = new careshare.common.PageText("member/join", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<section class="page-head">
  <div class="page-head-inner"><h1><%= pageTxt.text("member.join.head.title") %></h1><p><%= pageTxt.text("member.join.head.desc") %></p></div>
</section>

<main>
<%-- novalidate : 브라우저 기본 말풍선 대신 아래 스크립트가 공통 토스트로 알려 준다 (10월 6일 수정) --%>
<form method="post" action="<%=request.getContextPath()%>/member/joinProc.jsp" id="jf" novalidate>

  <div class="card2">
    <h2><%= pageTxt.text("member.join.type.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("member.join.type.desc") %></p>
    <div class="type-pick">
      <%-- 보호자의 회원 유형 코드는 USER 다 (DB 설계서 5.1). top.jsp · 돌봄 찾기 홈이 USER 로 구분한다. --%>
      <label><input type="radio" name="member_type" value="USER" checked>
        <span><b>보호자</b><small><%= pageTxt.text("member.join.type.user") %></small></span></label>
      <label><input type="radio" name="member_type" value="CAREGIVER">
        <span><b>돌보미</b><small><%= pageTxt.text("member.join.type.caregiver") %></small></span></label>
      <label><input type="radio" name="member_type" value="AGENCY">
        <span><b>기관</b><small><%= pageTxt.text("member.join.type.agency") %></small></span></label>
    </div>
  </div>

  <div class="card2">
    <h2><%= pageTxt.text("member.join.account.title") %></h2>
    <div class="field">
      <label>아이디<span class="req">*</span></label>
      <div class="inline">
        <input type="text" name="member_id" id="mid" maxlength="20" required>
        <button type="button" class="btn btn-ghost" onclick="checkId()">중복 확인</button>
      </div>
      <p class="chk-msg" id="idmsg"></p>
    </div>
    <div class="row">
      <div class="field">
        <label>비밀번호<span class="req">*</span></label>
        <input type="password" name="passwd" id="pw1" required>
      </div>
      <div class="field">
        <label>비밀번호 확인<span class="req">*</span></label>
        <input type="password" id="pw2" required>
      </div>
    </div>
    <p class="chk-msg" id="pwmsg"></p>
  </div>

  <div class="card2">
    <h2><%= pageTxt.text("member.join.contact.title") %></h2>
    <div class="row">
      <div class="field">
        <label>이름<span class="req">*</span></label>
        <input type="text" name="name" id="jname" maxlength="20" required>
      </div>
      <div class="field">
        <label>전화번호<span class="req">*</span></label>
        <input type="text" name="phone" id="jphone" placeholder="010-0000-0000" maxlength="20" required>
      </div>
    </div>
    <div class="field">
      <label>이메일</label>
      <input type="email" name="email" id="jemail" maxlength="50" placeholder="example@mail.com">
    </div>
    <div class="field">
      <label>주소<span class="req">*</span></label>
      <div class="inline">
        <input type="text" name="zipcode" id="zip" placeholder="우편번호" readonly style="max-width:130px">
        <button type="button" class="btn btn-ghost" onclick="findZip()">주소 찾기</button>
      </div>
      <input type="text" name="address1" id="addr1" placeholder="기본 주소" readonly
             style="margin-top:8px;background:#f6f9f8">
      <input type="text" name="address2" maxlength="100" placeholder="상세 주소 (동·호수)" style="margin-top:8px">
      <p class="chk-msg ok" style="color:#8a9694"><%= pageTxt.text("member.join.addr.note") %></p>
    </div>
  </div>

  <!-- 보호자를 고르면 나오는 부분 -->
  <%-- 돌봄 대상 (MEM-01 · MEM-06) — member_option 에 kind = TARGET 으로 들어간다.
       커뮤니티 홈의 맞춤 글과 돌봄 찾기 홈의 맞춤 돌보미 추천이 이 값을 쓴다.
       가입 뒤에는 마이페이지의 돌봄 프로필에서 고칠 수 있다. --%>
  <div class="card2 only" data-for="USER">
    <h2><%= pageTxt.text("member.join.target.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.join.target.desc") %></p>
    <div class="choice-grid">
      <label><input type="checkbox" name="target" value="SENIOR"><span>어르신</span></label>
      <label><input type="checkbox" name="target" value="DISABLED"><span>장애가 있는 가족</span></label>
      <label><input type="checkbox" name="target" value="INFANT"><span>영유아·아동</span></label>
      <label><input type="checkbox" name="target" value="ETC" id="tgEtc"><span>그 밖</span></label>
    </div>
    <div class="field" id="tgEtcWrap" style="display:none;margin-top:12px">
      <input type="text" name="target_etc" maxlength="50" placeholder="어떤 분인지 적어 주세요">
    </div>
    <%-- 장기요양등급 보유 여부 (MEM-01, 선택). 설계서가 "별도 동의 시에만 저장" 이라
         체크 하나로 "받았다 + 저장에 동의한다" 를 함께 받는다. 고르지 않으면 N (10월 7일 추가, B-12) --%>
    <div style="margin-top:22px">
      <h3 style="margin:0 0 8px;font-size:15px"><%= pageTxt.text("member.join.grade.title") %></h3>
      <label class="agree">
        <input type="checkbox" name="care_grade_yn" value="Y">
        <span><%= pageTxt.text("member.join.grade.check") %></span>
      </label>
      <p style="margin:6px 0 0;font-size:12px;color:#8a9694;line-height:1.6"><%= pageTxt.text("member.join.grade.note") %></p>
    </div>
  </div>

  <!-- 돌보미를 고르면 나오는 부분 -->
  <div class="card2 only" data-for="CAREGIVER">
    <h2><%= pageTxt.text("member.join.cg.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.join.cg.desc") %></p>
    <p style="font-size:13px;color:#5b6b68;line-height:1.8;margin:0">
      <%= pageTxt.text("member.join.cg.note") %>
    </p>
  </div>

  <!-- 기관을 고르면 나오는 부분 -->
  <div class="card2 only" data-for="AGENCY">
    <h2><%= pageTxt.text("member.join.agency.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.join.agency.desc") %></p>
    <p style="font-size:13px;color:#5b6b68;line-height:1.8;margin:0">
      <%= pageTxt.text("member.join.agency.note") %>
    </p>
  </div>

  <div class="card2">
    <label class="agree">
      <input type="checkbox" id="jagree" required>
      <span><%= pageTxt.text("member.join.agree") %></span>
    </label>
    <button type="submit" class="btn btn-primary" style="width:100%;height:50px;margin-top:20px">
      가입하기</button>
  </div>
</form>
</main>

<script>
/* 유형에 따라 보이는 칸을 바꾼다 */
function syncType(){
  var v = document.querySelector('input[name=member_type]:checked').value;
  document.querySelectorAll('.only').forEach(function(el){
    el.style.display = (el.dataset.for === v) ? 'block' : 'none';
  });
}
document.querySelectorAll('input[name=member_type]').forEach(function(r){
  r.addEventListener('change', syncType);
});
syncType();

/* 돌봄 대상에서 '그 밖' 을 고르면 직접 적는 칸을 연다 */
document.getElementById('tgEtc').addEventListener('change', function(){
  document.getElementById('tgEtcWrap').style.display = this.checked ? 'block' : 'none';
});

/* MEM-02 아이디 중복 확인 — idCheck.jsp 를 새 창으로 띄우거나 fetch 로 받는다 */
function checkId(){
  var id = document.getElementById('mid').value.trim();
  var m  = document.getElementById('idmsg');
  /* 서버(joinProc)와 같은 규칙 — 영문·숫자·밑줄 4~20자 (10월 6일 수정) */
  if (!/^[A-Za-z0-9_]{4,20}$/.test(id)) { m.className='chk-msg no'; m.textContent='아이디는 영문·숫자 4~20자로 적어 주세요.'; return; }

  /* idCheck.jsp 는 글자 하나만 돌려준다.  Y = 이미 있음 / N = 쓸 수 있음 */
  fetch('<%=request.getContextPath()%>/member/idCheck.jsp?member_id=' + encodeURIComponent(id))
    .then(function(r){ return r.text(); })
    .then(function(t){
      t = t.trim();
      if (t === 'N')      { m.className='chk-msg ok'; m.textContent='쓰실 수 있는 아이디입니다.'; idOk = true; }
      else if (t === 'Y') { m.className='chk-msg no'; m.textContent='이미 쓰고 있는 아이디입니다.'; idOk = false; }
      else                { m.className='chk-msg no'; m.textContent='아이디는 4자 이상이어야 합니다.'; idOk = false; }
    })
    .catch(function(){ m.className='chk-msg no'; m.textContent='확인하지 못했습니다. 잠시 뒤 다시 눌러 주세요.'; });
}

/* 중복 확인을 하지 않고 가입 버튼을 누르는 것을 막는다 */
var idOk = false;
document.getElementById('mid').addEventListener('input', function(){
  idOk = false;
  document.getElementById('idmsg').className = 'chk-msg';
});
/* 보내기 전에 차례대로 본다. 걸린 칸 하나만 알려 준다 (공통 토스트 + 칸 테두리, 10월 6일 수정)
   서버(joinProc)도 같은 규칙으로 한 번 더 본다 */
document.getElementById('jf').addEventListener('submit', function(e){
  var g = function(id){ return document.getElementById(id); };
  var msg = null, el = null;
  if (!/^[A-Za-z0-9_]{4,20}$/.test(g('mid').value.trim())) { el = g('mid');  msg = '아이디는 영문·숫자 4~20자로 적어 주세요.'; }
  else if (!idOk)                                          { el = g('mid');  msg = '아이디 중복 확인을 눌러 주세요.'; }
  else if (g('pw1').value.length < 4)                      { el = g('pw1');  msg = '비밀번호는 4자 이상 적어 주세요.'; }
  else if (g('pw1').value !== g('pw2').value)              { el = g('pw2');  msg = '비밀번호가 서로 다릅니다.'; }
  else if (!g('jname').value.trim())                       { el = g('jname'); msg = '이름을 적어 주세요.'; }
  else if (!/^[0-9-]{9,20}$/.test(g('jphone').value.trim())) { el = g('jphone'); msg = '전화번호를 숫자와 - 로 적어 주세요. 예 : 010-1234-5678'; }
  else if (g('jemail').value.trim() && g('jemail').value.indexOf('@') < 1) { el = g('jemail'); msg = '이메일 주소를 다시 확인해 주세요.'; }
  /* 주소 칸은 읽기 전용이라 브라우저 검사가 걸리지 않는다 */
  else if (!g('addr1').value)                              { el = g('addr1'); msg = '주소 찾기로 주소를 넣어 주세요.'; }
  /* 보호자는 돌봄이 필요한 분을 한 분 이상 고른다 (MEM-01, 10월 7일 추가) */
  else if (document.querySelector('input[name=member_type]:checked').value === 'USER'
           && !document.querySelector('input[name=target]:checked')) {
    el = document.querySelector('input[name=target]'); msg = '돌봄이 필요한 분을 한 분 이상 골라 주세요.';
    var grid = el.closest('.choice-grid');
    grid.classList.add('bad');
    grid.addEventListener('change', function(){ grid.classList.remove('bad'); }, { once: true });
    grid.scrollIntoView({ block: 'center' });
  }
  else if (!g('jagree').checked)                           { el = g('jagree'); msg = '약관에 동의해 주세요.'; }
  if (msg) { e.preventDefault(); warnField(el, msg); }
});

/* 비밀번호 확인 */
document.getElementById('pw2').addEventListener('input', function(){
  var a = document.getElementById('pw1').value, b = this.value;
  var m = document.getElementById('pwmsg');
  if (!b) { m.className='chk-msg'; return; }
  if (a === b) { m.className='chk-msg ok'; m.textContent='비밀번호가 같습니다.'; }
  else         { m.className='chk-msg no'; m.textContent='비밀번호가 다릅니다.'; }
});

/* MEM-03 주소 찾기 — zipcode 테이블을 area3 LIKE 로 찾는 창을 띄운다 */
function findZip(){
  window.open('<%=request.getContextPath()%>/member/zipcode.jsp', 'zip',
              'width=520,height=560,scrollbars=yes');
}
/* 우편번호 창에서 이 함수를 불러 값을 채운다 (opener.setZip(...)) */
function setZip(zip, addr){
  document.getElementById('zip').value   = zip;
  document.getElementById('addr1').value = addr;
}
</script>

<%@ include file="/inc/bottom.jsp" %>
