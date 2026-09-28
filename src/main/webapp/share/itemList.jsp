<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 15 · 기관 물품 관리      담당 : 쉐어 ②
   기능 : ITM-01 ~ ITM-05
   테이블 : product, item
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "share");            // 헤더 메뉴 활성화
request.setAttribute("title", "보유 물품 관리");   // 브라우저 탭 제목

/* 로그인 확인 — 기관 회원만 들어올 수 있다 */
if (session.getAttribute("idKey") == null || !"AGENCY".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

/* 검색 조건 */
String category = request.getParameter("category");
if (category == null) category = "";
int    nowPage     = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e2) {}

/* ──────────────────────────────────────────────────────────────
   TODO (쉐어 ②) — 아래 주석을 풀고 Mgr 을 연결한다.

   ItemMgr mgr = new ItemMgr();
   int agencyNo = mgr.getAgencyNo(idKey);                       // 로그인 기관 번호
   Vector<ProductBean> plist = mgr.listProduct(agencyNo, category, nowPage);
   int[] sum = mgr.getSummary(agencyNo);                        // 제품·실물·가능·대여중·점검 수
   int selProductNo = (request.getParameter("product_no")==null)
                      ? plist.get(0).getProductNo()
                      : Integer.parseInt(request.getParameter("product_no"));
   Vector<ItemBean> ilist = mgr.listItem(selProductNo);
   ────────────────────────────────────────────────────────────── */
%>
<%@ include file="/inc/top.jsp" %>

<style>
/* 이 화면 전용 — 요약 타일(.sum)은 기관 대시보드·마이페이지에서도 쓰므로
   팀장이 careshare.css 로 옮길 예정이다. 옮겨지면 이 블록에서 지운다. */
.sec{margin-bottom:30px}
.sec-head{display:flex;align-items:flex-end;justify-content:space-between;margin-bottom:14px}
.sec-head h2{margin:0;font-size:19px}
.sec-head p{margin:5px 0 0;font-size:13px;color:var(--sub)}
.thumb-sm{width:44px;height:44px;border-radius:11px;flex:none;
  background:linear-gradient(145deg,#edf7f5,#f7f5ef);display:grid;place-items:center;color:#7d9b95}
.pname{display:flex;align-items:center;gap:11px}
.pname b{font-size:14px;display:block}
.pname small{font-size:12px;color:#8a9694;display:block;margin-top:2px}
.act{display:flex;gap:6px;justify-content:flex-end}
.page-head-inner{display:flex;align-items:flex-end}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div style="flex:1">
      <div class="crumb">물품 관리 &nbsp;›&nbsp; <b>보유 물품</b></div>
      <h1>보유 물품 관리</h1>
      <p>제품은 모델 단위, 실물은 개별 1대입니다. 대여 가능 수량은 실물 상태로 계산됩니다.</p>
    </div>
    <a class="btn btn-primary" href="<%=request.getContextPath()%>/share/productForm.jsp">+ 제품 등록</a>
  </div>
</section>

<main class="wrap">

  <!-- ═══ 요약 ═══ -->
  <div class="sum">
    <div><b><%-- <%=sum[0]%> --%>12</b><span>등록 제품</span></div>
    <div><b><%-- <%=sum[1]%> --%>47</b><span>보유 실물</span></div>
    <div><b><%-- <%=sum[2]%> --%>28</b><span>대여 가능</span></div>
    <div><b><%-- <%=sum[3]%> --%>15</b><span>대여 중</span></div>
    <div class="warn"><b><%-- <%=sum[4]%> --%>4</b><span>점검·수리 중</span></div>
  </div>

  <!-- ═══ 제품 목록 ═══ -->
  <div class="sec">
    <div class="sec-head">
      <div>
        <h2>제품 목록</h2>
        <p>행을 선택하면 아래에 그 제품의 실물 목록이 표시됩니다.</p>
      </div>
    </div>

    <div class="tabs">
      <a class="<%= "".equals(category) ? "on" : "" %>"         href="?category=">전체<span class="n">12</span></a>
      <a class="<%= "SENIOR".equals(category) ? "on" : "" %>"   href="?category=SENIOR">어르신 복지용구<span class="n">8</span></a>
      <a class="<%= "DISABLED".equals(category) ? "on" : "" %>" href="?category=DISABLED">장애인 보조기기<span class="n">3</span></a>
      <a class="<%= "INFANT".equals(category) ? "on" : "" %>"   href="?category=INFANT">영유아 용품<span class="n">1</span></a>
    </div>

    <table class="list">
      <thead>
        <tr>
          <th style="width:230px">제품</th>
          <th style="width:110px">분류</th>
          <th style="width:130px">모델 · 규격</th>
          <th style="width:104px" class="r">월 대여료</th>
          <th style="width:80px"  class="c">급여</th>
          <th style="width:110px" class="c">보유 / 가능</th>
          <th style="width:150px" class="r">관리</th>
        </tr>
      </thead>
      <tbody>
<%--
  ════ TODO (쉐어 ②) ════
  아래 <tr> 두 개는 화면 확인용 샘플이다. Mgr 을 연결하면 지우고 이 반복문으로 감싼다.

  for (int i = 0; i < plist.size(); i++) {
      ProductBean p = plist.get(i);
      boolean sel = (p.getProductNo() == selProductNo);
%>
      <tr class="<%= sel ? "on" : "" %>"
          onclick="location.href='?product_no=<%=p.getProductNo()%>&category=<%=category%>'">
        <td>
          <div class="pname">
            <span class="thumb-sm"> ... 아이콘 ... </span>
            <span><b><%=p.getItemName()%></b><small><%=p.getMaker()%></small></span>
          </div>
        </td>
        <td><%= "SENIOR".equals(p.getCategory()) ? "어르신 복지용구"
              : "DISABLED".equals(p.getCategory()) ? "장애인 보조기기" : "영유아 용품" %></td>
        <td><%=p.getModelName()%> · <%=p.getSpec()%></td>
        <td class="r"><b><%=String.format("%,d", p.getRentFee())%>원</b></td>
        <td class="c">
          <span class="badge <%= "Y".equals(p.getBenefitYn()) ? "b-yellow" : "b-gray" %>">
            <%= "Y".equals(p.getBenefitYn()) ? "적용" : "미적용" %></span>
        </td>
        <td class="c"><%=p.getTotalCount()%>대 / <b style="color:#319c8c"><%=p.getAvailCount()%>대</b></td>
        <td class="r">
          <div class="act">
            <a class="btn btn-ghost btn-sm" href="?product_no=<%=p.getProductNo()%>">실물 관리</a>
            <a class="btn btn-ghost btn-sm" href="productForm.jsp?no=<%=p.getProductNo()%>">수정</a>
          </div>
        </td>
      </tr>
<%
  } // --for
--%>

        <!-- 샘플 행 1 (선택된 상태) -->
        <tr class="on">
          <td>
            <div class="pname">
              <span class="thumb-sm">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                  <circle cx="8" cy="18" r="3.6"/><circle cx="18.6" cy="18" r="2.2"/>
                  <path d="M8 18V6h2.7l3.2 8.4h4.7"/><path d="M5.8 6h4.2"/>
                </svg>
              </span>
              <span><b>수동 휠체어</b><small>대세의료기 · 2024년 등록</small></span>
            </div>
          </td>
          <td>어르신 복지용구</td>
          <td>DS-100 · 표준형</td>
          <td class="r"><b>22,000원</b></td>
          <td class="c"><span class="badge b-yellow">적용</span></td>
          <td class="c">7대 / <b style="color:#319c8c">5대</b></td>
          <td class="r">
            <div class="act">
              <a class="btn btn-ghost btn-sm" href="#">실물 관리</a>
              <a class="btn btn-ghost btn-sm" href="#">수정</a>
            </div>
          </td>
        </tr>

        <!-- 샘플 행 2 -->
        <tr>
          <td>
            <div class="pname">
              <span class="thumb-sm">
                <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
                  <path d="M6 20V9m12 11V9"/><path d="M5 9h14"/><path d="M8 9V5h8v4"/>
                  <circle cx="7" cy="21" r="1.4"/><circle cx="17" cy="21" r="1.4"/>
                </svg>
              </span>
              <span><b>보행보조차</b><small>실버케어 · 2024년 등록</small></span>
            </div>
          </td>
          <td>어르신 복지용구</td>
          <td>SW-200 · 4륜형</td>
          <td class="r"><b>18,000원</b></td>
          <td class="c"><span class="badge b-yellow">적용</span></td>
          <td class="c">9대 / <b style="color:#319c8c">6대</b></td>
          <td class="r">
            <div class="act">
              <a class="btn btn-ghost btn-sm" href="#">실물 관리</a>
              <a class="btn btn-ghost btn-sm" href="#">수정</a>
            </div>
          </td>
        </tr>
      </tbody>
    </table>

    <%-- TODO : 페이징도 Mgr 의 전체 건수로 계산한다. ch15 페이징 코드를 그대로 쓰면 된다 --%>
    <div class="pager">
      <a href="?nowPage=<%= (nowPage >1) ? nowPage-1 : 1 %>&category=<%=category%>">이전</a>
      <a class="on" href="#">1</a>
      <a href="?nowPage=2&category=<%=category%>">2</a>
      <a href="?nowPage=<%= nowPage+1 %>&category=<%=category%>">다음</a>
    </div>
  </div>

  <!-- ═══ 실물 목록 ═══ -->
  <div class="sec">
    <div class="sec-head">
      <div>
        <h2>실물 목록 — 수동 휠체어</h2>
        <p>대여 가능 수량은 이 목록의 상태로 자동 계산됩니다. 사진은 필수입니다.</p>
      </div>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/itemForm.jsp">+ 실물 추가 (묶음 등록)</a>
    </div>

    <table class="list">
      <thead>
        <tr>
          <th style="width:120px">관리번호</th>
          <th style="width:70px"  class="c">등급</th>
          <th style="width:110px" class="c">상태</th>
          <th style="width:120px">최근 소독일</th>
          <th style="width:140px">대여자</th>
          <th style="width:120px">반납 예정일</th>
          <th class="r">처리</th>
        </tr>
      </thead>
      <tbody>
<%--
  ════ TODO (쉐어 ②) ════
  상태 코드를 한글로 바꾸는 부분은 공통 메서드로 빼두면 다른 화면에서도 쓸 수 있다.

  for (int i = 0; i < ilist.size(); i++) {
      ItemBean it = ilist.get(i);
%>
      <tr>
        <td><b><%=it.getMgmtNo()%></b></td>
        <td class="c"><span class="badge b-mint"><%=gradeName(it.getGrade())%></span></td>
        <td class="c"><span class="badge <%=statusColor(it.getStatus())%>"><%=statusName(it.getStatus())%></span></td>
        <td><%=it.getLastCleanDate()%></td>
        ...
      </tr>
<%
  } // --for
--%>

        <tr>
          <td><b>WC-2024-001</b></td>
          <td class="c"><span class="badge b-mint">상</span></td>
          <td class="c"><span class="badge b-mint">대여 가능</span></td>
          <td>2026-09-18</td>
          <td style="color:#a3aead">—</td>
          <td style="color:#a3aead">—</td>
          <td class="r"><div class="act"><a class="btn btn-ghost btn-sm" href="#">수정</a></div></td>
        </tr>
        <tr>
          <td><b>WC-2024-002</b></td>
          <td class="c"><span class="badge b-mint">상</span></td>
          <td class="c"><span class="badge b-purple">대여 중</span></td>
          <td>2026-09-02</td>
          <td>김○○ 이용자</td>
          <td>2026-10-02</td>
          <td class="r"><div class="act"><a class="btn btn-ghost btn-sm" href="#">반납 처리</a></div></td>
        </tr>
        <tr>
          <td><b>WC-2024-003</b></td>
          <td class="c"><span class="badge b-gray">중</span></td>
          <td class="c"><span class="badge b-danger">연체</span></td>
          <td>2026-08-20</td>
          <td>박○○ 이용자</td>
          <td style="color:#b5613a"><b>2026-09-15</b> (7일)</td>
          <td class="r"><div class="act"><a class="btn btn-ghost btn-sm" href="#">반납 처리</a></div></td>
        </tr>
        <tr>
          <td><b>WC-2024-004</b></td>
          <td class="c"><span class="badge b-mint">상</span></td>
          <td class="c"><span class="badge b-yellow">예약됨</span></td>
          <td>2026-09-19</td>
          <td>이○○ 이용자</td>
          <td style="color:#a3aead">수령 대기</td>
          <td class="r"><div class="act"><a class="btn btn-ghost btn-sm" href="#">수령 처리</a></div></td>
        </tr>
        <tr>
          <td><b>WC-2024-005</b></td>
          <td class="c"><span class="badge b-gray">중</span></td>
          <td class="c"><span class="badge b-yellow">점검·소독 중</span></td>
          <td>2026-09-20</td>
          <td style="color:#a3aead">—</td>
          <td style="color:#a3aead">—</td>
          <td class="r"><div class="act"><a class="btn btn-ghost btn-sm" href="#">점검 완료</a></div></td>
        </tr>
      </tbody>
    </table>
  </div>

<%--
  ════ 등록된 제품이 없을 때 (JSP 에서 분기) ════
  if (plist.size() == 0) {
%>
  <div class="empty">
    <p>등록된 제품이 없어요.</p>
    <span>제품을 먼저 등록한 뒤 실물을 추가하세요.</span>
  </div>
<%
  }
--%>

</main>

<%@ include file="/inc/bottom.jsp" %>
