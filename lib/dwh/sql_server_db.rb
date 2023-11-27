class SqlServerDB

  def initialize(db_params)
    @db_params = db_params
    @db_params[:timeout] = 60
  end

  def connect
    return @conn if active_connection_present?
    begin
      puts "SQL Server Connecting"
      @conn =  TinyTds::Client.new @db_params
    rescue TinyTds::Error => e
      puts e.message
      close
      raise e
    end
  end

  def execute(stmt)
    connect unless  active_connection_present?
    puts "SQL Server Executing #{stmt}"
    begin
      @conn.execute stmt
    rescue PG::Error => e
      puts e.message
      close
      raise. e
    end
  end

  def close
    @conn.close if @conn.present? && !@conn.closed?
  end

  def active_connection_present?
    @conn.present? && @conn.active?
  end

end
