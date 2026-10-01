package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.share.ProductBean;

/**
 * 통합 검색 · 메인 화면의 용품 조회   담당 : 케어 ① (팀장)
 *
 * 통합 검색(totalSearch.jsp)은 검색어 하나로 세 영역을 한 번에 보여 준다.
 *   상황 태그  → TagMgr.matchTag
 *   용품       → 이 클래스
 *   커뮤니티   → BoardMgr.searchBoard
 * 용품 쪽 Mgr(ProductMgr · 쉐어 ①의 SearchMgr)은 기관 화면과 물품 검색 화면용이라
 * 건드리지 않고, 통합 검색에 필요한 조회만 여기에 따로 둔다.
 *
 * 이름을 SearchMgr 로 하지 않은 이유 : 쉐어 ①이 careshare.share 에 SearchMgr 를 만들
 * 예정이다. 같은 이름이 두 패키지에 있으면 JSP 에서 둘 다 import 할 때 컴파일 오류가 난다.
 *
 * 승인된 기관의 물품만 보여 준다. 승인 전·반려 기관의 물품은 검색에 나오면 안 된다.
 */
public class TotalSearchMgr {

	private DBConnectionMgr pool;

	public TotalSearchMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 품목명 · 제조사 · 모델명에 검색어가 들어간 용품.
	 * 지금 빌릴 수 있는 것부터, 같으면 많이 빌려 간 순으로.
	 */
	public Vector<ProductBean> searchProduct(String keyword, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ProductBean> vlist = new Vector<ProductBean>();

		try {
			con = pool.getConnection();
			sql = "select p.product_no, p.agency_no, p.category, p.item_name, p.maker, p.model_name,"
			    + "       p.rent_fee, p.benefit_yn, p.rental_count, a.agency_name, a.gu,"
			    + "       (select count(*) from item i"
			    + "         where i.product_no = p.product_no and i.status = 'AVAILABLE') as avail_cnt"
			    + "  from product p join agency a on p.agency_no = a.agency_no"
			    + " where a.approve_status = 'APPROVED'"
			    + "   and (p.item_name like ? or p.maker like ? or p.model_name like ?)"
			    + " order by 12 desc, 9 desc, 1"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, "%" + keyword + "%");
			pstmt.setInt(4, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ProductBean bean = new ProductBean();
				bean.setProductNo(rs.getInt("product_no"));
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setCategory(rs.getString("category"));
				bean.setItemName(rs.getString("item_name"));
				bean.setMaker(rs.getString("maker"));
				bean.setModelName(rs.getString("model_name"));
				bean.setRentFee(rs.getInt("rent_fee"));
				bean.setBenefitYn(rs.getString("benefit_yn"));
				bean.setRentalCount(rs.getInt("rental_count"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyGu(rs.getString("gu"));
				bean.setAvailableCount(rs.getInt("avail_cnt"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** searchProduct 와 같은 조건의 전체 건수. "외 N건" 에 쓴다. */
	public int countProduct(String keyword) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*)"
			    + "  from product p join agency a on p.agency_no = a.agency_no"
			    + " where a.approve_status = 'APPROVED'"
			    + "   and (p.item_name like ? or p.maker like ? or p.model_name like ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, "%" + keyword + "%");
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/**
	 * 인기 용품 — 메인 화면의 "인기 용품" 칸.
	 * 기관마다 같은 품목이 따로 등록되어 있으므로 품목 이름으로 묶는다.
	 * rentalCount 에 전체 누적 대여 수, agencyCount 에 지금 빌릴 수 있는 기관 수가 들어간다.
	 */
	public Vector<ProductBean> listPopularProduct(int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ProductBean> vlist = new Vector<ProductBean>();

		try {
			con = pool.getConnection();
			sql = "select p.item_name, sum(p.rental_count) as total,"
			    + "       count(distinct case when exists (select 1 from item i"
			    + "                                        where i.product_no = p.product_no"
			    + "                                          and i.status = 'AVAILABLE')"
			    + "                           then p.agency_no end) as agencies"
			    + "  from product p join agency a on p.agency_no = a.agency_no"
			    + " where a.approve_status = 'APPROVED'"
			    + " group by p.item_name"
			    + " order by 2 desc, 1"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ProductBean bean = new ProductBean();
				bean.setItemName(rs.getString("item_name"));
				bean.setRentalCount(rs.getInt("total"));
				bean.setAgencyCount(rs.getInt("agencies"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 상황 태그별 인기 물품 (STA-02) — 화면 5 추천 목록의 오른쪽에 쓴다.
	 *
	 * 이 요청서에 적은 상황 태그를 하나라도 같이 쓴 다른 요청서의 작성자들이
	 * 실제로 빌린 제품을 품목 이름으로 묶어, 많이 빌린 순으로 돌려준다.
	 *   · 실제로 빌린 것만 센다 — 신청·승인 단계와 취소·거절은 뺀다.
	 *     그래야 "많이 빌렸다" 가 된다.
	 *   · 요청서를 쓴 본인의 대여는 뺀다. 자기가 빌린 것을 추천받을 이유가 없다.
	 *   · 승인된 기관의 물품만 본다 (listPopularProduct 와 같은 규칙).
	 * rentalCount 에 이 상황에서 빌린 횟수, agencyCount 에 지금 빌릴 수 있는 기관 수가 들어간다.
	 *
	 * 상황 태그를 하나도 적지 않은 요청서는 고를 근거가 없어 빈 목록이 나온다.
	 * 화면에서 안내 문구로 받는다.
	 */
	public Vector<ProductBean> listPopularBySituation(int requestNo, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ProductBean> vlist = new Vector<ProductBean>();

		try {
			con = pool.getConnection();
			sql = "select p.item_name, count(*) as cnt,"
			    /* 지금 빌릴 수 있는 기관 수. 대여 기록과 상관없이 따로 센다.
			       아래 from 절은 "빌린 기록" 이라, 그 안에서 세면 재고는 있는데
			       이 상황에서 빌린 적이 없는 기관이 빠져 수가 적게 나온다. */
			    + "       (select count(distinct p2.agency_no)"
			    + "          from product p2 join agency a2 on a2.agency_no = p2.agency_no"
			    + "         where p2.item_name = p.item_name"
			    + "           and a2.approve_status = 'APPROVED'"
			    + "           and exists (select 1 from item i2"
			    + "                        where i2.product_no = p2.product_no"
			    + "                          and i2.status = 'AVAILABLE')) as agencies"
			    + "  from rental r"
			    + "  join product p on r.product_no = p.product_no"
			    + "  join agency  a on p.agency_no  = a.agency_no"
			    + " where r.status in ('RENTED', 'RETURNED', 'OVERDUE')"
			    + "   and a.approve_status = 'APPROVED'"
			    + "   and p.target_type = ifnull((select cr.target_type from care_request cr"
			    + "                               where cr.request_no = ?"
			    + "                                 and cr.target_type in ('SENIOR','DISABLED','INFANT')), p.target_type)"
			    + "   and r.member_id != (select member_id from care_request where request_no = ?)"
			    + "   and r.member_id in (select cr.member_id"
			    + "                         from care_request cr, request_option ro"
			    + "                        where ro.request_no = cr.request_no"
			    + "                          and ro.kind = 'SITUATION'"
			    + "                          and ro.tag_code in (select tag_code from request_option"
			    + "                                               where request_no = ? and kind = 'SITUATION'))"
			    + " group by p.item_name"
			    + " order by 2 desc, 1"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);   // 돌봄 대상이 같은 용품만
			pstmt.setInt(2, requestNo);   // 요청서를 쓴 본인 제외
			pstmt.setInt(3, requestNo);   // 같은 상황 태그
			pstmt.setInt(4, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ProductBean bean = new ProductBean();
				bean.setItemName(rs.getString("item_name"));
				bean.setRentalCount(rs.getInt("cnt"));
				bean.setAgencyCount(rs.getInt("agencies"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
}
