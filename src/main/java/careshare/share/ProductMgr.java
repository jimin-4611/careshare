package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

public class ProductMgr {
	private DBConnectionMgr pool;

	public ProductMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	// 기관별 제품 목록 조회
	public Vector<ProductBean> getProductList(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ProductBean> vlist = new Vector<ProductBean>();
		
		try {
			con = pool.getConnection();
			sql = "select * from product where agency_no = ? order by 1 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ProductBean bean = new ProductBean();

				bean.setProductNo(rs.getInt("product_no"));
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setCategory(rs.getString("category"));
				bean.setItemName(rs.getString("item_name"));
				bean.setMaker(rs.getString("maker"));
				bean.setModelName(rs.getString("model_name"));
				bean.setSpec(rs.getString("spec"));
				bean.setRentFee(rs.getInt("rent_fee"));
				bean.setMaxDays(rs.getInt("max_days"));
				bean.setBenefitYn(rs.getString("benefit_yn"));
				bean.setAvgSatisfaction(rs.getDouble("avg_satisfaction"));
				bean.setRentalCount(rs.getInt("rental_count"));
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

	// 제품 상세 보기
	public ProductBean getProduct(int productNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		ProductBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select * from product where product_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new ProductBean();

				bean.setProductNo(rs.getInt("product_no"));
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setCategory(rs.getString("category"));
				bean.setItemName(rs.getString("item_name"));
				bean.setMaker(rs.getString("maker"));
				bean.setModelName(rs.getString("model_name"));
				bean.setSpec(rs.getString("spec"));
				bean.setRentFee(rs.getInt("rent_fee"));
				bean.setMaxDays(rs.getInt("max_days"));
				bean.setBenefitYn(rs.getString("benefit_yn"));
				bean.setAvgSatisfaction(rs.getDouble("avg_satisfaction"));
				bean.setRentalCount(rs.getInt("rental_count"));
				bean.setRegDate(rs.getString("reg_date"));
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	// 제품 입력
	public void insertProduct(ProductBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into product (agency_no, category, item_name, maker, model_name, spec, rent_fee, max_days, benefit_yn) "
					+ "values (?, ?, ?, ?, ?, ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, bean.getAgencyNo());
			pstmt.setString(2, bean.getCategory());
			pstmt.setString(3, bean.getItemName());
			pstmt.setString(4, bean.getMaker());
			pstmt.setString(5, bean.getModelName());
			pstmt.setString(6, bean.getSpec());
			pstmt.setInt(7, bean.getRentFee());
			pstmt.setInt(8, bean.getMaxDays());
			pstmt.setString(9, bean.getBenefitYn());
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	// 제품 수정
	public void updateProduct(ProductBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update product set category = ?, item_name = ?, maker = ?, model_name = ?, spec = ?, rent_fee = ?, max_days = ?, "
					+ "benefit_yn = ? where product_no = ? and agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getCategory());
			pstmt.setString(2, bean.getItemName());
			pstmt.setString(3, bean.getMaker());
			pstmt.setString(4, bean.getModelName());
			pstmt.setString(5, bean.getSpec());
			pstmt.setInt(6, bean.getRentFee());
			pstmt.setInt(7, bean.getMaxDays());
			pstmt.setString(8, bean.getBenefitYn());
			pstmt.setInt(9, bean.getProductNo());
			pstmt.setInt(10, bean.getAgencyNo());
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	// 요약
	public int[] getSummary(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int[] sum = new int[5];
		
		try {
			con = pool.getConnection();
			sql = "select "
		            + "count(distinct p.product_no), "
		            + "count(i.item_no), "
		            + "sum(case when i.status = 'AVAILABLE' then 1 else 0 end), "
		            + "sum(case when i.status = 'RENTED' then 1 else 0 end), "
		            + "sum(case when i.status in ('CHECKING', 'REPAIR') then 1 else 0 end) "
		            + "from product p left join item i on p.product_no = i.product_no "
		            + "where p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();
			
			if (rs.next()) {
	            sum[0] = rs.getInt(1);
	            sum[1] = rs.getInt(2);
	            sum[2] = rs.getInt(3);
	            sum[3] = rs.getInt(4);
	            sum[4] = rs.getInt(5);
	        }

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return sum;
	}
}
