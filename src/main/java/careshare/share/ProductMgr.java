package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.Map;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.UploadFileBean;

public class ProductMgr {
	private DBConnectionMgr pool;

	public ProductMgr() {
		pool = DBConnectionMgr.getInstance();
	}
	
	///// 쉐어② 담당 ///////////////////////////////////////////////////
	/**
	 * 기간 회원의 member_id를 이용하여 agency_no를 조회
	 * 제품 등록 및 기간별 제품 조회 시 사용
	 */
	public int getAgencyNo(String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int agencyNo = 0;

	    try {
	        con = pool.getConnection();
	        sql = "select agency_no from agency where member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, memberId);

	        rs = pstmt.executeQuery();
	        if (rs.next()) {
	            agencyNo = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return agencyNo;
	}
	
	/**
	 * 해당 기관에 등록된 전체 제품 목록을 조회
	 * 최신 등록 제품부터 조회
	 */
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
				bean.setTargetType(rs.getString("target_type"));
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

	/**
	 * 해당 기관의 제품을 카테고리별로 조회
	 * category가 비어 있으면 전체 제품을 조회
	 */
	public Vector<ProductBean> getProductList(int agencyNo, String category){
		Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    Vector<ProductBean> vlist = new Vector<ProductBean>();

	    try {
	        con = pool.getConnection();

	        sql = "select * from product where agency_no = ? ";

	        if (category != null && !category.equals("")) {
	            sql += "and category = ? ";
	        }

	        sql += "order by 1 desc";

	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);

	        if (category != null && !category.equals("")) {
	            pstmt.setString(2, category);
	        }

	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            ProductBean bean = new ProductBean();

	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setAgencyNo(rs.getInt("agency_no"));
	            bean.setCategory(rs.getString("category"));
	            bean.setTargetType(rs.getString("target_type"));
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
	
	/**
	 * product_no를 이용하여 제품 상세 정보를 조회
	 * 제품 수정 화면에서 기존 정보를 불러올 때 사용
	 */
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
				bean.setTargetType(rs.getString("target_type"));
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

	/**
	 * 새로운 제품 정보를 product 테이블에 등록
	 * 등록 후 생성된 product_no는 제품 사진을 upload_file과 연결할 때 사용
	 */
	public int insertProduct(ProductBean bean) {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int productNo = 0;

	    try {
	        con = pool.getConnection();
	        sql = "insert into product "
	            + "(agency_no, category, target_type, item_name, maker, model_name, spec, "
	            + "rent_fee, max_days, benefit_yn) "
	            + "values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
	        pstmt = con.prepareStatement(sql, PreparedStatement.RETURN_GENERATED_KEYS);
	        pstmt.setInt(1, bean.getAgencyNo());
	        pstmt.setString(2, bean.getCategory());
	        pstmt.setString(3,bean.getTargetType());
	        pstmt.setString(4, bean.getItemName());
	        pstmt.setString(5, bean.getMaker());
	        pstmt.setString(6, bean.getModelName());
	        pstmt.setString(7, bean.getSpec());
	        pstmt.setInt(8, bean.getRentFee());
	        pstmt.setInt(9, bean.getMaxDays());
	        pstmt.setString(10, bean.getBenefitYn());

	        pstmt.executeUpdate();

	        rs = pstmt.getGeneratedKeys();

	        if (rs.next()) {
	            productNo = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }

	    return productNo;
	}

	/**
	 * 등록된 제품 정보를 수정
	 * product_no와 agency_no가 모두 일치하는 제품을 수정
	 */
	public void updateProduct(ProductBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update product set category = ?, target_type = ?, item_name = ?, maker = ?, model_name = ?, spec = ?, rent_fee = ?, max_days = ?, "
					+ "benefit_yn = ? where product_no = ? and agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getCategory());
			pstmt.setString(2, bean.getTargetType());
			pstmt.setString(3, bean.getItemName());
			pstmt.setString(4, bean.getMaker());
			pstmt.setString(5, bean.getModelName());
			pstmt.setString(6, bean.getSpec());
			pstmt.setInt(7, bean.getRentFee());
			pstmt.setInt(8, bean.getMaxDays());
			pstmt.setString(9, bean.getBenefitYn());
			pstmt.setInt(10, bean.getProductNo());
			pstmt.setInt(11, bean.getAgencyNo());
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 제품에 연결된 공개 이용 후기의 평균 만족도를 다시 계산한다.
	 */
	public void updateAvgSatisfaction(int productNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update product set avg_satisfaction = ("
					+ "select ifnull(round(avg(b.satisfaction), 1), 0.0) "
					+ "from board b "
					+ "join rental r on b.rental_no = r.rental_no "
					+ "where b.category = 'REVIEW' "
					+ "and b.status not in ('HIDDEN', 'DELETED') "
					+ "and r.product_no = ?) "
					+ "where product_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			pstmt.setInt(2, productNo);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}
	
	/**
	 * 기관의 제품 및 실물 현황을 조회
	 * 
	 * 반환 배열 구성
	 * [0]: 등록 제품 수
	 * [1]: 전체 실물 수
	 * [2]: 대여 가능 수
	 * [3]: 대여 중 수
	 * [4]: 점검, 수리 중 수
	 */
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

	/**
	 * 기관이 등록한 제품의 카테고리별 개수를 조회한다.
	 * DB에 저장된 카테고리를 기준으로 동적으로 집계한다.
	 */
	public Map<String, Integer> getCategoryCount(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Map<String, Integer> categoryCount = new HashMap<String, Integer>();

	    try {
	        con = pool.getConnection();
	        sql = "select category, count(*) from product where agency_no = ? group by category order by category";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            categoryCount.put(
	                rs.getString("category"),
	                rs.getInt(2)
	            );
	        }
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return categoryCount;
	}

	/**
	 * 기관의 제품 개수를 조회
	 * category가 비어 있으면 전체 제품 개수를 조회
	 */
	public int getProductCount(int agencyNo, String category) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int count = 0;

	    try {
	        con = pool.getConnection();
	        sql = "select count(*) from product where agency_no = ? ";
	        if (category != null && !category.equals("")) {
	            sql += "and category = ?";
	        }
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        if (category != null && !category.equals("")) {
	            pstmt.setString(2, category);
	        }

	        rs = pstmt.executeQuery();
	        if (rs.next()) {
	            count = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 사용 중인 물품 카테고리 목록을 조회
	 * 제품 등록 화면의 카테고리 선택 목록에서 사용
	 * (참고) 기타 카테고리가 없을 경우 추가
	 */
	public Vector<String> getCategoryList() {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<String> vlist = new Vector<String>();

	    try {
	        con = pool.getConnection();
	        sql = "select tag_name from tag where tag_kind = ? and use_yn = ? order by sort_no";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, "ITEM");
	        pstmt.setString(2, "Y");
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            vlist.add(rs.getString("tag_name"));
	        }

	        if (!vlist.contains("기타")) {
	            vlist.add("기타");
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 기관의 제품 목록을 페이징하여 조회
	 * category가 비어 있으면 전체 제품을 대상으로 조회
	 */
	public Vector<ProductBean> getProductList(int agencyNo, String category, int start, int pageSize) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<ProductBean> vlist = new Vector<ProductBean>();

	    try {
	        con = pool.getConnection();
	        sql = "select * from product where agency_no = ? ";
	        if (category != null && !category.equals("")) {
	            sql += "and category = ? ";
	        }
	        sql += "order by 1 desc limit ?, ?";
	        pstmt = con.prepareStatement(sql);

	        int idx = 1;
	        pstmt.setInt(idx++, agencyNo);
	        if (category != null && !category.equals("")) {
	            pstmt.setString(idx++, category);
	        }
	        pstmt.setInt(idx++, start);
	        pstmt.setInt(idx, pageSize);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            ProductBean bean = new ProductBean();

	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setAgencyNo(rs.getInt("agency_no"));
	            bean.setCategory(rs.getString("category"));
	            bean.setTargetType(rs.getString("target_type"));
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
	
	///////////////////////////////////////////////////////////////////////////////////////////////
	/// 제품 사진 DB 처리
	///////////////////////////////////////////////////////////////////////////////////////////////
	
	/**
	 * 제품 대표 사진 정보를 upload_file 테이블에 등록
	 */
	public void insertProductFile(UploadFileBean bean) {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size) values ('PRODUCT', ?, ?, ?, ?)";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, bean.getTargetNo());
	        pstmt.setString(2, bean.getOriginName());
	        pstmt.setString(3, bean.getSavedName());
	        pstmt.setInt(4, bean.getFileSize());
	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt);
	    }
	}
	
	/**
	 * 제품 번호로 대표 사진 정보를 조회
	 */
	public UploadFileBean getProductFile(int productNo) {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    UploadFileBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select * from upload_file where use_kind = 'PRODUCT' and target_no = ? order by file_no desc limit 1";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, productNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            bean = new UploadFileBean();

	            bean.setFileNo(rs.getInt("file_no"));
	            bean.setUseKind(rs.getString("use_kind"));
	            bean.setTargetNo(rs.getInt("target_no"));
	            bean.setOriginName(rs.getString("origin_name"));
	            bean.setSavedName(rs.getString("saved_name"));
	            bean.setFileSize(rs.getInt("file_size"));
	            bean.setRegDate(rs.getString("reg_date"));
	        }
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return bean;
	}
	
	/**
	 * 제품 번호에 연결된 대표 사진 정보를 삭제
	 */
	public void deleteProductFile(int productNo) {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "delete from upload_file where use_kind = 'PRODUCT' and target_no = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, productNo);

	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt);
	    }
	}
}
