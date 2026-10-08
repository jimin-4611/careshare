package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.UploadFileBean;

public class ItemMgr {
	private DBConnectionMgr pool;
	
	public ItemMgr() {
		pool = DBConnectionMgr.getInstance();
	}
	
	///// 쉐어② 담당 ///////////////////////////////////////////////////
	/**
	 * 실물 번호로 개별 실물 정보를 조회한다.
	 */
	public ItemBean getItem(int itemNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    ItemBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select * from item where item_no = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, itemNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            bean = new ItemBean();

	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setMgmtNo(rs.getString("mgmt_no"));
	            bean.setGrade(rs.getString("grade"));
	            bean.setStatus(rs.getString("status"));
	            bean.setLastCleanDate(rs.getString("last_clean_date"));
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
	 * 제품 번호에 해당하는 개별 실물 목록을 조회
	 */
	public Vector<ItemBean> getItemList(int productNo){
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;	
		Vector<ItemBean> vlist = new Vector<ItemBean>();

		try {
			con = pool.getConnection();
			sql = "select * from item where product_no = ? order by 1 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			rs = pstmt.executeQuery();
			
			while (rs.next()) {
	            ItemBean bean = new ItemBean();

	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setMgmtNo(rs.getString("mgmt_no"));
	            bean.setGrade(rs.getString("grade"));
	            bean.setStatus(rs.getString("status"));
	            bean.setLastCleanDate(rs.getString("last_clean_date"));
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
	 * 제품의 전체 보유 수량과 대여 가능한 수량을 조회
	 */
	public int[] getItemCount(int productNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int[] count = new int[2];

	    try {
	        con = pool.getConnection();
	        sql = "select count(*), sum(case when status = 'AVAILABLE' then 1 else 0 end) from item where product_no = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, productNo);
	        rs = pstmt.executeQuery();
	        
	        if (rs.next()) {
	            count[0] = rs.getInt(1);
	            count[1] = rs.getInt(2);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 제품의 실물 상태별 수량을 조회
	 * 전체, 대여 가능, 대여 중, 점검·수리 수량 순으로 반환
	 */
	public int[] getItemStatusCount(int productNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int[] count = new int[4];

	    try {
	        con = pool.getConnection();
	        sql = "select count(*), "
	            + "sum(case when status = 'AVAILABLE' then 1 else 0 end), "
	            + "sum(case when status = 'RENTED' then 1 else 0 end), "
	            + "sum(case when status in ('CHECKING', 'REPAIR') then 1 else 0 end) "
	            + "from item where product_no = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, productNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            count[0] = rs.getInt(1);
	            count[1] = rs.getInt(2);
	            count[2] = rs.getInt(3);
	            count[3] = rs.getInt(4);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 새로운 개별 실물 정보를 등록
	 * 등록 후 생성된 item_no를 반환한다.
	 */
	public int insertItem(ItemBean bean) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int itemNo = 0;

	    try {
	        con = pool.getConnection();
	        sql = "insert into item (product_no, mgmt_no, grade, status, last_clean_date) values (?, ?, ?, ?, ?)";
	        pstmt = con.prepareStatement(sql, PreparedStatement.RETURN_GENERATED_KEYS);
	        pstmt.setInt(1, bean.getProductNo());
	        pstmt.setString(2, bean.getMgmtNo());
	        pstmt.setString(3, bean.getGrade());
	        pstmt.setString(4, bean.getStatus());
	        pstmt.setString(5, bean.getLastCleanDate());
	        pstmt.executeUpdate();
	        rs = pstmt.getGeneratedKeys();

	        if (rs.next()) {
	            itemNo = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return itemNo;
	}
	
	/** (추가)
	 * 여러 실물과 사진 정보를 하나의 트랜잭션으로 등록
	 * 모두 성공하면 true, 하나라도 실패하면 rollback 후 false
	 */
	public boolean insertItemsBatch(
	        int productNo,
	        int agencyNo,
	        int quantity,
	        String grade,
	        String lastCleanDate,
	        String photoOrigin,
	        java.util.List<String> savedNames,
	        java.util.List<Integer> fileSizes) {

	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    boolean success = false;

	    try {
	    	if (quantity < 1 || quantity > 100
	    	        || savedNames == null
	    	        || fileSizes == null
	    	        || savedNames.size() != quantity
	    	        || fileSizes.size() != quantity
	    	        || photoOrigin == null
	    	        || photoOrigin.trim().isEmpty()) {
	    	    return false;
	    	}

	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        // 같은 제품에 대한 동시 등록을 직렬화
	        pstmt = con.prepareStatement("select product_no from product "
	            + "where product_no = ? and agency_no = ? for update"
	        );
	        pstmt.setInt(1, productNo);
	        pstmt.setInt(2, agencyNo);
	        rs = pstmt.executeQuery();

	        if (!rs.next()) {
	            throw new java.sql.SQLException("제품 접근 권한 없음");
	        }
	        rs.close();
	        rs = null;
	        pstmt.close();
	        pstmt = null;

	        // 현재 마지막 관리번호 조회
	        pstmt = con.prepareStatement("select ifnull(max(cast(substring_index(mgmt_no, '-', -1) "
	            + "as unsigned)), 0) from item where product_no = ?"
	        );
	        pstmt.setInt(1, productNo);
	        rs = pstmt.executeQuery();

	        if (!rs.next()) {
	            throw new java.sql.SQLException("관리번호 조회 실패");
	        }

	        int nextNo = rs.getInt(1) + 1;
	        rs.close();
	        rs = null;
	        pstmt.close();
	        pstmt = null;

	        String itemSql = "insert into item (product_no, mgmt_no, grade, status, last_clean_date) values (?, ?, ?, 'AVAILABLE', ?)";
	        String fileSql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size) values ('ITEM', ?, ?, ?, ?)";

	        for (int i = 0; i < quantity; i++) {
	            String mgmtNo = String.format("IT%04d-%02d", productNo, nextNo + i);

	            pstmt = con.prepareStatement(itemSql, PreparedStatement.RETURN_GENERATED_KEYS);
	            pstmt.setInt(1, productNo);
	            pstmt.setString(2, mgmtNo);
	            pstmt.setString(3, grade);
	            pstmt.setString(4, lastCleanDate);

	            if (pstmt.executeUpdate() != 1) throw new java.sql.SQLException("실물 등록 실패");

	            rs = pstmt.getGeneratedKeys();
	            if (!rs.next()) throw new java.sql.SQLException("실물 번호 생성 실패");

	            int itemNo = rs.getInt(1);
	            rs.close();
	            rs = null;
	            pstmt.close();
	            pstmt = null;

	            // 사진이 있으면 실물마다 사진 정보 등록
	            if (!savedNames.isEmpty()) {
	                pstmt = con.prepareStatement(fileSql);
	                pstmt.setInt(1, itemNo);
	                pstmt.setString(2, photoOrigin);
	                pstmt.setString(3, savedNames.get(i));
	                pstmt.setInt(4, fileSizes.get(i));

	                if (pstmt.executeUpdate() != 1) throw new java.sql.SQLException("사진 정보 등록 실패");

	                pstmt.close();
	                pstmt = null;
	            }
	        }

	        con.commit();
	        success = true;
	    } catch (Exception e) {
	        e.printStackTrace();

	        if (con != null) {
	            try {
	                con.rollback();
	            } catch (Exception ex) {
	                ex.printStackTrace();
	            }
	        }
	    } finally {
	        if (con != null) {
	            try {
	                con.setAutoCommit(true);
	            } catch (Exception e) {
	                e.printStackTrace();
	            }
	        }

	        pool.freeConnection(con, pstmt, rs);
	    }
	    return success;
	}
	
	/** (수정)
	 * 등록된 개별 실물 정보를 수정
	 * 수정 성공 여부 반환
	 */
	public boolean updateItem(ItemBean bean) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    String sql = null;
	    boolean result = false;

	    try {
	        con = pool.getConnection();
	        sql = "update item set mgmt_no = ?, grade = ?, status = ?, last_clean_date = ? where item_no = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, bean.getMgmtNo());
	        pstmt.setString(2, bean.getGrade());
	        pstmt.setString(3, bean.getStatus());
	        pstmt.setString(4, bean.getLastCleanDate());
	        pstmt.setInt(5, bean.getItemNo());
	        result = pstmt.executeUpdate() > 0;

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt);
	    }
	    return result;
	}

	/**
	 * 대여 중인 실물의 대여자, 반납 예정일, 대여 번호를 조회
	 */
	public String[] getRentalInfo(int itemNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    String[] info = new String[3];

	    try {
	        con = pool.getConnection();
	        sql = "select user_name, due_date, rental_no from rental where item_no = ? "
	            + "and status in ('RENTED', 'OVERDUE') order by 3 desc";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, itemNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            info[0] = rs.getString(1);
	            info[1] = rs.getString(2);
	            info[2] = rs.getString(3);
	        }
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return info;
	}
	
	/**
	 * 제품의 다음 실물 관리번호를 생성한다.
	 * 형식 : IT0148-04
	 */
	public String getNextMgmtNo(int productNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    String mgmtNo = null;

	    try {
	        con = pool.getConnection();
	        sql = "select ifnull(max(cast(substring_index(mgmt_no, '-', -1) as unsigned)), 0) + 1 "
	            + "from item where product_no = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, productNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            int nextNo = rs.getInt(1);
	            mgmtNo = String.format(
	                "IT%04d-%02d",
	                productNo,
	                nextNo
	            );
	        }
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return mgmtNo;
	}
	
	///////////////////////////////////////////////////////////////////////////////////////////////
	/// 실물 사진 DB 처리
	///////////////////////////////////////////////////////////////////////////////////////////////
	
	/**
	* 실물 사진 정보를 upload_file 테이블에 등록
	*/
	public void insertItemFile(UploadFileBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size) values ('ITEM', ?, ?, ?, ?)";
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
	 * 실물 번호로 사진 정보를 조회
	 */
	public UploadFileBean getItemFile(int itemNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		UploadFileBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select * from upload_file where use_kind = 'ITEM' and target_no = ? order by file_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, itemNo);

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
	 * 실물 번호에 연결된 사진 정보를 삭제
	 */
	public void deleteItemFile(int itemNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from upload_file " + "where use_kind = 'ITEM' and target_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, itemNo);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/** (추가)
	 * 실물 대표 사진 정보를 트랜잭션으로 교체
	 * 실패하면 기존 사진 DB 정보를 복구
	 */
	public boolean replaceItemFile(UploadFileBean bean) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    boolean success = false;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        /* 기존 실물 사진 DB 정보 삭제 */
	        String deleteSql = "delete from upload_file where use_kind = 'ITEM' and target_no = ?";
	        pstmt = con.prepareStatement(deleteSql);
	        pstmt.setInt(1, bean.getTargetNo());
	        pstmt.executeUpdate();
	        pstmt.close();
	        pstmt = null;

	        /* 새 실물 사진 DB 정보 등록 */
	        String insertSql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size) values ('ITEM', ?, ?, ?, ?)";
	        pstmt = con.prepareStatement(insertSql);
	        pstmt.setInt(1, bean.getTargetNo());
	        pstmt.setString(2, bean.getOriginName());
	        pstmt.setString(3, bean.getSavedName());
	        pstmt.setInt(4, bean.getFileSize());

	        if (pstmt.executeUpdate() != 1) {
	            throw new java.sql.SQLException("실물 사진 정보 등록 실패");
	        }

	        con.commit();
	        success = true;

	    } catch (Exception e) {
	        e.printStackTrace();

	        if (con != null) {
	            try {
	                con.rollback();
	            } catch (Exception rollbackError) {
	                rollbackError.printStackTrace();
	            }
	        }

	    } finally {
	        if (con != null) {
	            try {
	                con.setAutoCommit(true);
	            } catch (Exception e) {
	                e.printStackTrace();
	            }
	        }

	        pool.freeConnection(con, pstmt);
	    }
	    return success;
	}
	
	/**
	 * 수리 중인 실물을 수리 완료 처리한다.
	 * REPAIR 상태인 실물만 AVAILABLE 상태로 변경한다.
	 */
	public void completeRepair(int itemNo, String cleanDate) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "update item set status = 'AVAILABLE', last_clean_date = ? where item_no = ? and status = 'REPAIR'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, cleanDate);
	        pstmt.setInt(2, itemNo);
	        
	        int updated = pstmt.executeUpdate();
	        if (updated == 1) new RentalMgr().sendReturnAvailableAlerts(itemNo);

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt);
	    }
	}

	/* ── 아래는 쉐어① 이 만든 것. 대여 신청 화면(화면 12)이 쓴다 ── */
	/* 제품 번호로 제품 정보를 조회한다.*/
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
	
	/**
	 * 제품에 현재 대여 중인 실물이 있는지 확인
	 */
	public boolean hasRentedItem(int productNo) {

		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();

			sql = "select item_no from item "
					+ "where product_no = ? "
					+ "and status = 'RENTED' "
					+ "limit 1";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);

			rs = pstmt.executeQuery();

			flag = rs.next();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return flag;
	}
}
