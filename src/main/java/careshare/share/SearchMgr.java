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

	public Vector<AgencyBean> searchAgency(
			String keyword,
			String category,
			String gu,
			String[] agencyType,
			boolean availableOnly,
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

		if (keyword == null) keyword = "";
		if (category == null) category = "";
		if (gu == null) gu = "";
		if (nowPage < 1) nowPage = 1;
		if (pageSize < 1) pageSize = 5;

		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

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

		start = (nowPage - 1) * pageSize;

		try {
			con = pool.getConnection();
			sql = "SELECT "
					+ "a.agency_no, a.member_id, a.agency_name, a.agency_type, "
					+ "a.agency_code, a.biz_no, a.zipcode, a.addr1, a.addr2, "
					+ "a.gu, a.phone, a.open_time, a.intro, a.approve_status, "
					+ "a.reject_reason, a.reg_date "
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
					+ "AND (? = 0 OR i.status = 'AVAILABLE')"
					+ ") "
					+ "AND (? = '' OR a.gu = ?) "
					+ "AND (? = 0 OR a.agency_type IN (?, ?, ?)) "
					+ "ORDER BY 3 ASC "
					+ "LIMIT ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, categoryCode);
			pstmt.setString(3, categoryCode);
			pstmt.setInt(4, availableOnly ? 1 : 0);
			pstmt.setString(5, gu);
			pstmt.setString(6, gu);
			pstmt.setInt(7, typeCount);
			pstmt.setString(8, type1);
			pstmt.setString(9, type2);
			pstmt.setString(10, type3);
			pstmt.setInt(11, start);
			pstmt.setInt(12, pageSize);
			rs = pstmt.executeQuery();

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

	public int getSearchCount(
			String keyword,
			String category,
			String gu,
			String[] agencyType,
			boolean availableOnly) {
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

		if (keyword == null) keyword = "";
		if (category == null) category = "";
		if (gu == null) gu = "";

		if ("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if ("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		} else {
			categoryCode = category;
		}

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
					+ "AND (? = 0 OR i.status = 'AVAILABLE')"
					+ ") "
					+ "AND (? = '' OR a.gu = ?) "
					+ "AND (? = 0 OR a.agency_type IN (?, ?, ?))";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, categoryCode);
			pstmt.setString(3, categoryCode);
			pstmt.setInt(4, availableOnly ? 1 : 0);
			pstmt.setString(5, gu);
			pstmt.setString(6, gu);
			pstmt.setInt(7, typeCount);
			pstmt.setString(8, type1);
			pstmt.setString(9, type2);
			pstmt.setString(10, type3);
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

	public int getAvailableCount(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int availableCount = 0;

		try {
			con = pool.getConnection();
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

	public int getMinRentFee(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int minRentFee = 0;

		try {
			con = pool.getConnection();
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
