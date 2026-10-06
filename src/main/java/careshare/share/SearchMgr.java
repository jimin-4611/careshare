package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

public class SearchMgr {
	private DBConnectionMgr pool;

	public SearchMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	// 검색 조건에 맞는 기관을 조회하고, 화면에 표시할 기관 목록을 페이지 단위로 반환한다.
	public Vector<AgencyBean> searchAgency(
			String keyword,
			String category,
			String gu,
			String[] agencyType,
			boolean availableOnly,
			boolean benefitOnly,
			boolean prioritizeBenefit,
			String sort,
			int nowPage,
			int pageSize) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();
		AgencyBean bean = null;
		String categoryCode = "";
		String type1 = "";
		String type2 = "";
		String type3 = "";
		int typeCount = 0;
		int start = 0;
		int paramIndex = 0;
		String orderBy = "";

		// 검색어, 분류, 지역을 입력하지 않은 경우 빈 문자열로 바꿔 해당 조건을 생략할 수 있게 한다.
		if (keyword == null) keyword = "";
		if (category == null) category = "";
		if (gu == null) gu = "";
		if (!"대여 가능 수량순".equals(sort) && !"최저 대여료순".equals(sort)) {
			sort = "대여 가능 수량순";
		}
		if (nowPage < 1) nowPage = 1;
		if (pageSize < 1) pageSize = 5;

		// 화면에서 사용하는 한글 분류명을 DB에 저장된 분류 코드값으로 변환한다.
		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

		// 선택된 기관 유형을 SQL의 PUBLIC, BRANCH, RENTAL 조건에 사용할 세 칸으로 정리한다.
		if (agencyType != null && agencyType.length > 0) {
			typeCount = agencyType.length;
			for (int i = 0; i < agencyType.length; i++) {
				if ("PUBLIC".equals(agencyType[i])
						&& !"PUBLIC".equals(type1)
						&& !"PUBLIC".equals(type2)
						&& !"PUBLIC".equals(type3)) {
					if ("".equals(type1)) type1 = "PUBLIC";
					else if ("".equals(type2)) type2 = "PUBLIC";
					else if ("".equals(type3)) type3 = "PUBLIC";
				} else if ("BRANCH".equals(agencyType[i])
						&& !"BRANCH".equals(type1)
						&& !"BRANCH".equals(type2)
						&& !"BRANCH".equals(type3)) {
					if ("".equals(type1)) type1 = "BRANCH";
					else if ("".equals(type2)) type2 = "BRANCH";
					else if ("".equals(type3)) type3 = "BRANCH";
				} else if ("RENTAL".equals(agencyType[i])
						&& !"RENTAL".equals(type1)
						&& !"RENTAL".equals(type2)
						&& !"RENTAL".equals(type3)) {
					if ("".equals(type1)) type1 = "RENTAL";
					else if ("".equals(type2)) type2 = "RENTAL";
					else if ("".equals(type3)) type3 = "RENTAL";
				}
			}
		}

		// 현재 페이지에서 건너뛸 데이터 수를 계산한다. 첫 페이지는 0번 데이터부터 시작한다.
		start = (nowPage - 1) * pageSize;

		// 화면에 있는 정렬값만 허용하고, SCH-04 급여 우선 정렬은 항상 첫 번째로 유지한다.
		if ("대여 가능 수량순".equals(sort)) {
			orderBy = "ORDER BY 17 DESC, ("
					+ "SELECT COUNT(*) FROM product sp "
					+ "JOIN item si ON sp.product_no = si.product_no "
					+ "WHERE sp.agency_no = a.agency_no "
					+ "AND sp.item_name LIKE ? "
					+ "AND (? = '' OR sp.category = ?) "
					+ "AND (? = 0 OR si.status = 'AVAILABLE') "
					+ "AND (? = 0 OR sp.benefit_yn = 'Y') "
					+ "AND si.status = 'AVAILABLE') DESC, 3 ASC ";
		} else if ("최저 대여료순".equals(sort)) {
			orderBy = "ORDER BY 17 DESC, ("
					+ "SELECT IFNULL(MIN(sp.rent_fee), 0) FROM product sp "
					+ "JOIN item si ON sp.product_no = si.product_no "
					+ "WHERE sp.agency_no = a.agency_no "
					+ "AND sp.item_name LIKE ? "
					+ "AND (? = '' OR sp.category = ?) "
					+ "AND (? = 0 OR si.status = 'AVAILABLE') "
					+ "AND (? = 0 OR sp.benefit_yn = 'Y')) ASC, 3 ASC ";
		} else {
			orderBy = "ORDER BY 17 DESC, 3 ASC ";
		}

		try {
			con = pool.getConnection();
			// agency를 기준으로 검색하되, product와 item을 통해 조건에 맞는 물품을 보유한 기관만 조회한다.
			sql = "SELECT "
					+ "a.agency_no, a.member_id, a.agency_name, a.agency_type, "
					+ "a.agency_code, a.biz_no, a.zipcode, a.addr1, a.addr2, "
					+ "a.gu, a.phone, a.open_time, a.intro, a.approve_status, "
					+ "a.reject_reason, a.reg_date, "
					+ "CASE WHEN ? = 1 AND EXISTS ("
					+ "SELECT 1 FROM product bp "
					+ "JOIN item bi ON bp.product_no = bi.product_no "
					+ "WHERE bp.agency_no = a.agency_no "
					+ "AND bp.item_name LIKE ? "
					+ "AND (? = '' OR bp.category = ?) "
					+ "AND bp.benefit_yn = 'Y' "
					+ "AND bp.target_type = 'SENIOR' "
					+ "AND (? = 0 OR bi.status = 'AVAILABLE') "
					+ ") THEN 1 ELSE 0 END AS benefit_priority "
					+ "FROM agency a "
					+ "WHERE a.member_id IS NOT NULL "
					+ "AND a.approve_status = 'APPROVED' "
					+ "AND a.agency_type IN ('PUBLIC', 'BRANCH', 'RENTAL') "
					// EXISTS는 기관 자체의 중복 행을 만들지 않고, 조건에 맞는 물품이 하나라도 있는 기관만 확인하기 위해 사용한다.
					+ "AND EXISTS ("
					+ "SELECT 1 FROM product p "
					+ "JOIN item i ON p.product_no = i.product_no "
					+ "WHERE p.agency_no = a.agency_no "
					+ "AND p.item_name LIKE ? "
					+ "AND (? = '' OR p.category = ?) "
					// 대여 가능 여부를 선택한 경우에만 실제 item의 상태가 AVAILABLE인 물품을 대상으로 한다.
					+ "AND (? = 0 OR i.status = 'AVAILABLE') "
					// 급여 적용 조건을 선택한 경우 product.benefit_yn이 Y인 물품만 대상으로 한다.
					+ "AND (? = 0 OR p.benefit_yn = 'Y') "
					+ ") "
					// 지역을 선택하지 않으면 전체 지역, 선택하면 해당 구의 기관만 조회한다.
					+ "AND (? = '' OR a.gu = ?) "
					+ "AND (? = 0 OR a.agency_type IN (?, ?, ?)) "
					+ orderBy
					+ "LIMIT ?, ?";
			// 검색 조건을 PreparedStatement에 순서대로 넣어 SQL Injection을 막고 조건값을 안전하게 전달한다.
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, prioritizeBenefit ? 1 : 0);
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, categoryCode);
			pstmt.setString(4, categoryCode);
			pstmt.setInt(5, availableOnly ? 1 : 0);
			pstmt.setString(6, "%" + keyword + "%");
			pstmt.setString(7, categoryCode);
			pstmt.setString(8, categoryCode);
			pstmt.setInt(9, availableOnly ? 1 : 0);
			pstmt.setInt(10, benefitOnly ? 1 : 0);
			pstmt.setString(11, gu);
			pstmt.setString(12, gu);
			pstmt.setInt(13, typeCount);
			pstmt.setString(14, type1);
			pstmt.setString(15, type2);
			pstmt.setString(16, type3);
			paramIndex = 17;
			if ("대여 가능 수량순".equals(sort) || "최저 대여료순".equals(sort)) {
				pstmt.setString(paramIndex++, "%" + keyword + "%");
				pstmt.setString(paramIndex++, categoryCode);
				pstmt.setString(paramIndex++, categoryCode);
				pstmt.setInt(paramIndex++, availableOnly ? 1 : 0);
				pstmt.setInt(paramIndex++, benefitOnly ? 1 : 0);
			}
			pstmt.setInt(paramIndex++, start);
			pstmt.setInt(paramIndex, pageSize);
			rs = pstmt.executeQuery();

			// 조회된 각 기관의 컬럼을 AgencyBean에 담아 화면에 전달할 목록에 추가한다.
			while (rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));
				vlist.add(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return vlist;
	}

	// 같은 검색 조건에 해당하는 전체 기관 수를 구해 페이지 수 계산에 사용한다.
	public int getSearchCount(
			String keyword,
			String category,
			String gu,
			String[] agencyType,
			boolean availableOnly,
			boolean benefitOnly) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String categoryCode = "";
		String type1 = "";
		String type2 = "";
		String type3 = "";
		int typeCount = 0;
		int totalCount = 0;

		// 목록 조회와 같은 방식으로 검색어, 분류, 지역의 미입력 상태를 빈 문자열로 처리한다.
		if (keyword == null) keyword = "";
		if (category == null) category = "";
		if (gu == null) gu = "";

		// 검색 목록 조회와 동일하게 화면용 한글 분류명을 DB 코드값으로 변환한다.
		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

		// 선택된 기관 유형을 SQL 조건에 넣을 수 있도록 PUBLIC, BRANCH, RENTAL 값으로 정리한다.
		if (agencyType != null && agencyType.length > 0) {
			typeCount = agencyType.length;
			for (int i = 0; i < agencyType.length; i++) {
				if ("PUBLIC".equals(agencyType[i])
						&& !"PUBLIC".equals(type1)
						&& !"PUBLIC".equals(type2)
						&& !"PUBLIC".equals(type3)) {
					if ("".equals(type1)) type1 = "PUBLIC";
					else if ("".equals(type2)) type2 = "PUBLIC";
					else if ("".equals(type3)) type3 = "PUBLIC";
				} else if ("BRANCH".equals(agencyType[i])
						&& !"BRANCH".equals(type1)
						&& !"BRANCH".equals(type2)
						&& !"BRANCH".equals(type3)) {
					if ("".equals(type1)) type1 = "BRANCH";
					else if ("".equals(type2)) type2 = "BRANCH";
					else if ("".equals(type3)) type3 = "BRANCH";
				} else if ("RENTAL".equals(agencyType[i])
						&& !"RENTAL".equals(type1)
						&& !"RENTAL".equals(type2)
						&& !"RENTAL".equals(type3)) {
					if ("".equals(type1)) type1 = "RENTAL";
					else if ("".equals(type2)) type2 = "RENTAL";
					else if ("".equals(type3)) type3 = "RENTAL";
				}
			}
		}

		try {
			con = pool.getConnection();
			// 목록 조회와 같은 조건으로 COUNT(*)를 실행해 페이징에 필요한 전체 결과 수만 계산한다.
			sql = "SELECT COUNT(*) "
					+ "FROM agency a "
					+ "WHERE a.member_id IS NOT NULL "
					+ "AND a.approve_status = 'APPROVED' "
					+ "AND a.agency_type IN ('PUBLIC', 'BRANCH', 'RENTAL') "
					+ "AND EXISTS ("
					+ "SELECT 1 FROM product p "
					+ "JOIN item i ON p.product_no = i.product_no "
					+ "WHERE p.agency_no = a.agency_no "
					+ "AND p.item_name LIKE ? "
					+ "AND (? = '' OR p.category = ?) "
					+ "AND (? = 0 OR i.status = 'AVAILABLE') "
					+ "AND (? = 0 OR p.benefit_yn = 'Y') "
					+ ") "
					+ "AND (? = '' OR a.gu = ?) "
					+ "AND (? = 0 OR a.agency_type IN (?, ?, ?))";
			// 목록 조회와 같은 순서로 검색 조건을 PreparedStatement에 설정한다.
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, categoryCode);
			pstmt.setString(3, categoryCode);
			pstmt.setInt(4, availableOnly ? 1 : 0);
			pstmt.setInt(5, benefitOnly ? 1 : 0);
			pstmt.setString(6, gu);
			pstmt.setString(7, gu);
			pstmt.setInt(8, typeCount);
			pstmt.setString(9, type1);
			pstmt.setString(10, type2);
			pstmt.setString(11, type3);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				totalCount = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return totalCount;
	}

	// 현재 검색 조건에 맞는 급여 적용 제품을 기관이 보유했는지 확인해 결과 배지에 사용한다.
	public boolean hasBenefitProduct(
			int agencyNo,
			String keyword,
			String category,
			boolean availableOnly) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String categoryCode = "";
		boolean hasBenefit = false;

		if (keyword == null) keyword = "";
		if (category == null) category = "";

		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

		try {
			con = pool.getConnection();
			sql = "SELECT COUNT(*) "
					+ "FROM product p "
					+ "JOIN item i ON p.product_no = i.product_no "
					+ "WHERE p.agency_no = ? "
					+ "AND p.item_name LIKE ? "
					+ "AND (? = '' OR p.category = ?) "
					+ "AND p.benefit_yn = 'Y' "
					+ "AND (? = 0 OR i.status = 'AVAILABLE')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, categoryCode);
			pstmt.setString(4, categoryCode);
			pstmt.setInt(5, availableOnly ? 1 : 0);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				hasBenefit = rs.getInt(1) > 0;
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return hasBenefit;
	}

	// 화면 10 카드에서 현재 검색 조건에 포함되는 실물만 대상으로 대여 가능 수량을 집계한다.
	public int getSearchAvailableCount(
			int agencyNo,
			String keyword,
			String category,
			boolean availableOnly,
			boolean benefitOnly) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String categoryCode = "";
		int availableCount = 0;

		if (keyword == null) keyword = "";
		if (category == null) category = "";

		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

		try {
			con = pool.getConnection();
			sql = "SELECT COUNT(*) "
					+ "FROM product p "
					+ "JOIN item i ON p.product_no = i.product_no "
					+ "WHERE p.agency_no = ? "
					+ "AND p.item_name LIKE ? "
					+ "AND (? = '' OR p.category = ?) "
					+ "AND (? = 0 OR i.status = 'AVAILABLE') "
					+ "AND (? = 0 OR p.benefit_yn = 'Y') "
					+ "AND i.status = 'AVAILABLE'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, categoryCode);
			pstmt.setString(4, categoryCode);
			pstmt.setInt(5, availableOnly ? 1 : 0);
			pstmt.setInt(6, benefitOnly ? 1 : 0);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				availableCount = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return availableCount;
	}

	// 화면 10 카드에서 검색 대상 제품의 상태와 관계없는 전체 실물 수량을 집계한다.
	public int getSearchTotalItemCount(
			int agencyNo,
			String keyword,
			String category,
			boolean benefitOnly) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String categoryCode = "";
		int totalItemCount = 0;

		if (keyword == null) keyword = "";
		if (category == null) category = "";

		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

		try {
			con = pool.getConnection();
			sql = "SELECT COUNT(*) "
					+ "FROM product p "
					+ "JOIN item i ON p.product_no = i.product_no "
					+ "WHERE p.agency_no = ? "
					+ "AND p.item_name LIKE ? "
					+ "AND (? = '' OR p.category = ?) "
					+ "AND (? = 0 OR p.benefit_yn = 'Y')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, categoryCode);
			pstmt.setString(4, categoryCode);
			pstmt.setInt(5, benefitOnly ? 1 : 0);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				totalItemCount = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return totalItemCount;
	}

	// 화면 10 카드에서 현재 검색 조건에 포함되는 제품 중 최저 월 대여료를 조회한다.
	public int getSearchMinRentFee(
			int agencyNo,
			String keyword,
			String category,
			boolean availableOnly,
			boolean benefitOnly) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String categoryCode = "";
		int minRentFee = 0;

		if (keyword == null) keyword = "";
		if (category == null) category = "";

		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

		try {
			con = pool.getConnection();
			sql = "SELECT IFNULL(MIN(p.rent_fee), 0) "
					+ "FROM product p "
					+ "JOIN item i ON p.product_no = i.product_no "
					+ "WHERE p.agency_no = ? "
					+ "AND p.item_name LIKE ? "
					+ "AND (? = '' OR p.category = ?) "
					+ "AND (? = 0 OR i.status = 'AVAILABLE') "
					+ "AND (? = 0 OR p.benefit_yn = 'Y')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, categoryCode);
			pstmt.setString(4, categoryCode);
			pstmt.setInt(5, availableOnly ? 1 : 0);
			pstmt.setInt(6, benefitOnly ? 1 : 0);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				minRentFee = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return minRentFee;
	}

	public int getAvailableCount(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int availableCount = 0;

		try {
			con = pool.getConnection();
			// 특정 기관이 현재 대여할 수 있는 실물 물품의 개수를 집계한다.
			sql = "SELECT COUNT(*) "
					+ "FROM item i "
					+ "JOIN product p ON i.product_no = p.product_no "
					+ "WHERE p.agency_no = ? "
					+ "AND i.status = 'AVAILABLE'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				availableCount = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return availableCount;
	}

	public int getTotalItemCount(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int totalItemCount = 0;

		try {
			con = pool.getConnection();
			// 특정 기관이 보유한 대여 가능 여부와 관계없는 전체 실물 물품 수를 집계한다.
			sql = "SELECT COUNT(*) "
					+ "FROM item i "
					+ "JOIN product p ON i.product_no = p.product_no "
					+ "WHERE p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				totalItemCount = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return totalItemCount;
	}

	public double getAvgSatisfaction(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		double avgSatisfaction = 0.0;

		try {
			con = pool.getConnection();
			// 후기 평점이 있는 제품만 대상으로 기관의 평균 만족도를 계산한다.
			sql = "SELECT IFNULL(ROUND(AVG(NULLIF(p.avg_satisfaction, 0)), 1), 0) "
					+ "FROM product p "
					+ "WHERE p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				avgSatisfaction = rs.getDouble(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return avgSatisfaction;
	}

	public int getRentalCount(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int rentalCount = 0;

		try {
			con = pool.getConnection();
			// 기관이 보유한 제품의 누적 대여 횟수를 합산한다.
			sql = "SELECT IFNULL(SUM(p.rental_count), 0) "
					+ "FROM product p "
					+ "WHERE p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				rentalCount = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return rentalCount;
	}

	public int getMinRentFee(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int minRentFee = 0;

		try {
			con = pool.getConnection();
			// 특정 기관의 물품 중 가장 낮은 대여료를 조회하며, 값이 없으면 0으로 처리한다.
			sql = "SELECT IFNULL(MIN(p.rent_fee), 0) "
					+ "FROM product p "
					+ "WHERE p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				minRentFee = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return minRentFee;
	}
}
