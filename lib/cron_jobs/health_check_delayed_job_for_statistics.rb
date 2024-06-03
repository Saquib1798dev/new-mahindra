require_relative '../../config/environment'
require 'logger'
puts "************HEALTH CHECK DELAYED JOB FOR **************"


def default_settings
  YAML.load_file("config/shipx_config.yml").presence || {}
end

def health_check_for_statistics_delayed_job_stop?
  Rails.logger.info "Running health_check_delayed_job_stopped? method"
  Delayed::Job.where('locked_at IS NOT NULL AND failed_at IS NULL').blank?
end

def count_jobs_locked_not_null
  Rails.logger.info "Running count_jobs_locked_not_null method"
  Delayed::Job.where("last_error NOT LIKE '%ActiveRecord::RecordNotFound%'").where('locked_at IS NOT NULL').count
end

def execute_active_jobs_queries
  @aj = Delayed::Job.where(failed_at: nil).where('locked_by is not null').all
  puts "\nActive Jobs: #{@aj.count} \n"
  @aj.each do |j|
    method = $1 if j.handler.match(/args:\n- (:[^\n]*)/m)
    object = $1.to_s.gsub(/^.*(object:|class )/, '') if j.handler.match(/\nobject: ([^\n]*)/m)
    puts "\n #{j.id} - #{j.queue} -- #{j.locked_by} - #{j.run_at}- #{object}##{ method}:  #{(j.locked_at - j.run_at).round(1)}:  #{(Time.now-j.locked_at).round(1)}"
  end
  Rails.logger.info "Running execute_active_jobs_queries method"
  return @aj.count                                                     
end

def execute_dj_queries
  # Connect to the database using ActiveRecord connection
  connection = ActiveRecord::Base.connection
  # Define SQL queries
  query_1 = <<~SQL
    SELECT COUNT(1) AS count_records,
           DATE_ADD(MIN(run_at), INTERVAL 330 MINUTE) AS earliest,
           DATE_ADD(NOW(), INTERVAL 330 MINUTE)
    FROM delayed_jobs
    WHERE failed_at IS NULL
  SQL

  query_2 = <<~SQL
    SELECT queue,
           COUNT(1) AS processable,
           DATE_ADD(MIN(run_at), INTERVAL 330 MINUTE) AS unlocked
    FROM delayed_jobs
    WHERE failed_at IS NULL
      AND locked_at IS NULL
      AND run_at < NOW()
    GROUP BY queue
    ORDER BY queue
  SQL

  # Execute each query and fetch the results
  result_1 = connection.execute(query_1).first
  result_2 = connection.execute(query_2)

  # Display the results
  puts "Delayed Jobs Statistics:"
  puts "  Total Count: #{result_1[0]}"
  puts "  Earliest Run Time: #{result_1[1]}"
  puts "  Current Time: #{result_1[2]}"
  puts "\nProcessable Jobs by Queue:"
  # Convert array of arrays to array
  result_2.each do |row|
    puts "Queue: #{row[0]}, Processable Count: #{row[1]}, Unlocked Time: #{row[2]}"
  end
end

def health_check_for_statistics_number_of_process  #### need to update count only
  output = %x{ps aux | grep delayed_job | wc -l}
  return output.to_i  if output.present?
end

def check_pid_into_active_jobs
  active_jobs = Delayed::Job.where(failed_at: nil).where('locked_by is not null')
  process_pids_array = %x{ps aux | grep delayed_job | grep -v grep | awk '{print $2}'}.strip.split("\n").map(&:to_i)
  dj_locked_by_pids = []
  active_jobs.each {|i|  dj_locked_by_pids << i.locked_by.scan(/\d+/).last }
  dj_locked_by_pids = dj_locked_by_pids.map(&:to_i)
  pids_not_in_process = dj_locked_by_pids - process_pids_array
  res = []
  pids_not_in_process.each do |i|
    res << Delayed::Job.where('locked_by LIKE ?', "%pid:#{i}%")
  end
  Rails.logger.info "Dj Before update: #{res.count}"
  res = res.compact.reject {|inner_array| inner_array.empty? }.flatten
  puts "#{res.count}"
  res.map {|dj| dj.locked_by = nil;dj.save }
  Rails.logger.info "Dj After update: #{res.inspect}"
end

def check_number_of_pids_folder_on_appserver ###count
  tmp_folder_path = Rails.root.join('tmp')
  if Dir.exist?(tmp_folder_path)
    pids_folder = tmp_folder_path.join('pids')
    Dir.chdir(pids_folder)
    entries = Dir.entries(".")
  end
  Rails.logger.info "Running check_number_of_pids_folder_on_appserver method"
  return entries.select {|i| i.starts_with?("delayed_job")}.count
end

def check_memory_cpu_use
  # Execute the 'top' command with options and redirect output to a file
  folder_path = Rails.root.join("public/statistics")
  # Check if the folder exists
  unless File.directory?(folder_path)
    # Create the folder if it doesn't exist
    begin
      FileUtils.mkdir_p(folder_path)
      puts "Folder '#{folder_path}' created successfully."
    rescue => e
      puts "Error creating folder: #{e.message}"
    end
  else
    puts "Folder '#{folder_path}' already exists."
  end
  top_output = %x{top -b -n 1 | head -n 5}
  @chk_memory_path = Rails.root.join("public/statistics/memory_utilization_#{Time.now.strftime('file_%Y%m%d_%H%M')}.txt")
  File.open(@chk_memory_path, "a") do |file|
    file.puts "
    #{top_output}"
  end
  Rails.logger.info "Running check_memory_cpu_use method"
end

def total_cpu_use
  top_output = %x{top -b -n 1 | awk '/^[ ]*[0-9]+/ {sum += $9} END {print sum / 8}'}
  top_output = top_output.strip.to_f
  Rails.logger.info "Output health check cpu:#{top_output}"
  return top_output
end


def read_file_contents
  @file_path = Rails.root.join("public/statistics/memory_utilization_#{Time.now.strftime('file_%Y%m%d_%H%M')}.txt")
    begin
      # Open the file in read mode
      File.open(@file_path, "r") do |file|
        # Read all content from the file and store it in a string variable
        file_contents = file.read
        return file_contents
      end
    rescue Errno::ENOENT => e
      # Handle file not found error
      puts "Error: File not found - #{e.message}"
      return nil
    rescue => e
      # Handle other errors that may occur during file reading
      puts "Error: An unexpected error occurred - #{e.message}"
      return nil
    end
end

  # Read the contents of the file
  @response1 = health_check_for_statistics_delayed_job_stop?()
  @response2 = count_jobs_locked_not_null()
  @response3 = execute_active_jobs_queries()
  @response4 = execute_dj_queries()
  @response5 = health_check_for_statistics_number_of_process()
  @response6 = check_number_of_pids_folder_on_appserver()
  check_memory_cpu_use()        ###create file and dump data
  @response7 = read_file_contents()
  @response8 = total_cpu_use()
@email_body = <<~BODY
  - Start delayed jobs at <=> #{Time.current}
  - Is delayed job stop <=> #{@response1}
  - Locked at is not Null  <=> #{@response2}
  - Active jobs result   <=> #{@response3}
  - DJ result  <=> #{@response4}
  - No of process running <=> #{@response5}
  - No of pid files <=> #{@response6}
  - Memory cpu use <=> #{@response7}
  - CPU use <=> #{@response8}
  - End delayed jobs at <=> #{Time.current}
BODY

def statistics_dj_data
  users = ["29003244@mahindralogistics.com","khairnar.rakesh1@mahindralogistics.com"]
  Rails.logger.info("Email user: #{users.inspect}")
  users_mail = NotificationMailer.statistics_dj_attachments_email(users, @email_body).deliver
  Rails.logger.info("Result: #{users_mail.inspect}")
end

statistics_dj_data()