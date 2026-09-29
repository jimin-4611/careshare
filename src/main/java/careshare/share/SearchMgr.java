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
	
	public Vector<SearchBean> searchAgency(
			String keyword, 
			String category, 
			String gu,
			String[] agencyType, 
			boolean benefitOnly,
			boolean availablOnly, 
			String sort) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<SearchBean> vlist = new Vector<SearchBean>();
		
		String categoryCode = "";
		if("어르신 복지용구".equals(category)) {
			categoryCode = "SENIOR";
		} else if ("장애인 보조기기".equals(category)) {
			categoryCode = "DISABLED";
		} else if("영유아 용품".equals(category)) {
			categoryCode = "INFANT";
		}
		try {
			con = pool.getConnection();
			sql = "SELECT "
					+ "a.agency_no, "
					+ "a.agency_name, "
					+ "a.agency_type, "
					+ "CONCAT(IFNULL(a.addr1, ''), ' ', IFNULL(a.addr2, '')) AS address, "
					+ "a.benefit_Yn, "
					+ "COUNT(CASE WHEN i.status = 'AVAILABLE' THEN 1 END) AS available_cnt, " 
					+ "COUNT(i.item_no) AS total_cnt, " 
					+ "MIN(p.rent_fee) AS min_fee  " 
					+ "FROM agency a " 
					+ "JOIN product p ON a.agency_no = p.agency_no " 
					+ "JOIN item i ON p.product_no = i.product_no " 
					+ "WHERE p.item_name LIKE ? "
					+ "AND (? = ' ' OR p.category = ?) "
					+ "AND (? = ' ' OR a.gu = ?) "
					+ "AND("
					+ "? = 0 "
					+ "OR a.agency_type = ? "
					+ "OR a.agency_type = ? "
					+ "OR a.agency_type = ?"
					+ ")"
					+ "AND (? = 0 OR p.benefit_yn = 'Y') "
					+ "GROUP BY a.agency_no, a.agency_name, a.agency_type, " 
					+ ",a.address, p.benefit_yn "
					+ "HAVING COUNT(CASE WHEN i.status = 'AVAILABLE' THEN 1 END) > 0";
					if ("fee".equals(sort)) {
					    sql += "ORDER BY min_fee ASC";
					} else if ("available".equals(sort)) {
					    sql += "ORDER BY available_cnt DESC";
					} else {
					    sql += "ORDER BY a.agency_name ASC";
					} ;
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1,  "%" + keyword + "%");
			pstmt.setString(2,  categoryCode);
			pstmt.setString(3,  categoryCode);
			pstmt.setString(4,  gu);
			pstmt.setString(5,  gu);
			
			int typeCount = agencyType == null ? 0 : agencyType.length;
			
			String type1 = "";
			String type2 = "";
			String type3 = "";
			
			if(agencyType != null) {
				if(agencyType.length > 0) type1 = agencyType[0];
				if(agencyType.length > 1) type2 = agencyType[1];
				if(agencyType.length > 2) type3 = agencyType[2];
			}
			
			pstmt.setInt(6, typeCount);
			pstmt.setString(7, type1);
			pstmt.setString(8, type2);
			pstmt.setString(9, type3);
			
			rs = pstmt.executeQuery();

			while(rs.next()) {
			    SearchBean bean = new SearchBean();
			    bean.setAgencyNo(rs.getInt("agency_no"));
			    bean.setAgencyName(rs.getString("agency_name"));
			    bean.setAgencyType(rs.getString("agency_type"));
			    bean.setAddress(rs.getString("address"));
			    bean.setBenefitYn(rs.getString("benefit_yn"));
			    bean.setAvailableCnt(rs.getInt("available_cnt"));
			    bean.setTotalCnt(rs.getInt("total_cnt"));
			    bean.setMinFee(rs.getInt("min_fee"));
			    vlist.add(bean);
			}
			
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
		return vlist;
	}
	
	
	
	
	
	
	
	
	
	
	
	
	
}
