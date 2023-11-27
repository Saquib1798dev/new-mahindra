class RedshiftDB

  def initialize(db_params)
    @db_params = db_params
  end

  def connect
    return @conn if active_connection_present?
    begin
    puts "Redshift Connecting"
      @conn = PG.connect @db_params
    rescue PG::Error => e
      puts e.message
      raise e
    end
  end

  def execute(stmt)
    connect unless  active_connection_present?
    puts "Redshift Executing #{stmt}"
    begin
      @conn.exec stmt
    rescue PG::Error => e
      puts e.message
      close
      raise e
    end
  end

  def execute_and_close(stmt)
    res = execute(stmt)
    close
    res
  end

  def close
    @conn.close if @conn.present?  && !@conn.finished?
  end

  def active_connection_present?
    @conn.present? && !@conn.finished? && @conn.status == PG::Constants::CONNECTION_OK
  end

  def copy_file(s3_path, table_name, id_field, iam_role)
    temp_table = "#{table_name}_#{(Time.current.to_f*1000).round}"
    create_temp_table_stmt = "create temp table #{temp_table}  (like  #{table_name})"
    load_stmt = "copy #{temp_table} from '#{s3_path}' iam_role '#{iam_role}'  json 'auto' dateformat 'auto' timeformat 'auto' maxerror 1"
	  delete_stmt = "delete from #{table_name} using #{temp_table}  where #{table_name}.#{id_field} = #{temp_table}.#{id_field}"
    insert_stmt = "insert into #{table_name} select * from #{temp_table}"
    destroy_temp_table_stmt =  "drop table #{temp_table}"
    begin 
      execute create_temp_table_stmt
      execute "BEGIN TRANSACTION"
      execute load_stmt
      # Upsert from temp table to main table
		  execute delete_stmt
      execute insert_stmt
      execute "END TRANSACTION"
      execute destroy_temp_table_stmt
    rescue PG::Error => e
      puts e.message
      raise e
    ensure
      close
    end
  end
end
