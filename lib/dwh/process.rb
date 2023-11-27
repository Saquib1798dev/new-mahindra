#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")


VER_AZURE_DB_V01="azure_db_v0.1"
VER_REDSHIFT_V01="redshift_v0.1"
VER_FILE_V01="file_v0.1"

def save_arr_to_file(arr, file_path, dwh_type_ver)
  File.open(file_path, 'w') do |file|
    case dwh_type_ver
    when VER_AZURE_DB_V01, VER_FILE_V01
      file.puts(arr.to_json)
    when VER_REDSHIFT_V01
      arr.map{|o| file.puts(o.to_json)}
    else
      abort "ERROR: DWH Type version not supported"
    end
  end
  puts "Saved file to #{File.expand_path(file_path)}"
end

def post_process(entity, file_path, batch_id, shipx_customer_id, config)
  case config[:dwh_type]
  when VER_AZURE_DB_V01
    post_process_for_azure_db_v01(entity, file_path, batch_id, shipx_customer_id, config)
  when VER_REDSHIFT_V01
    post_process_for_redshift_v01(entity, file_path, batch_id, shipx_customer_id, config)
  when VER_FILE_V01
    post_process_for_file_v01(entity, file_path, batch_id, shipx_customer_id, config)
  else
    abort "ERROR: DWH Type version not supported"
  end
end

def post_process_for_azure_db_v01(entity, file_path, batch_id, shipx_customer_id, config)
  blob_client = Azure::Storage::Blob::BlobService.create(
    storage_account_name: config[:storage][:account_name], 
    storage_access_key: config[:storage][:access_key]
  )
  container_name = config[:storage][:bucket]
  blob_name = file_path_on_cloud(shipx_customer_id, entity, batch_id)
  blob_client.create_block_blob(container_name, blob_name, IO.binread(File.expand_path(file_path)))
  puts "Copied #{file_path} to Azure #{container_name} #{blob_name}"
end

def post_process_for_redshift_v01(entity, file_path, batch_id, shipx_customer_id, config)
  storage_config = config[:storage]
  client =  Fog::Storage.new(provider: 'AWS', region: storage_config[:region], aws_access_key_id: storage_config[:access_key], aws_secret_access_key: storage_config[:secret_key])
  bucket = storage_config[:bucket]
  directory = client.directories.new(key: bucket)
  _file_path_on_cloud = file_path_on_cloud(shipx_customer_id, entity, batch_id)
  file = directory.files.create(key: _file_path_on_cloud, body: File.open(File.expand_path(file_path)))
  puts "Copied #{file_path} to S3 #{bucket} #{_file_path_on_cloud}"
  client = RedshiftDB.new(config[:db])
  entity_info = Rails.application.config.dwh.entity_info[entity]
  abort("Error: Entity Info is not available") unless entity_info.present?
  client.copy_file("s3://#{bucket}/#{_file_path_on_cloud}", entity_info[:table_name], entity_info[:id_field], config[:iam_role])
  puts "Successfully Upserted data to Redshift"
  AnalyticsJob.sweep_batch(batch_id, AnalyticsJob::PURPOSE_UPSERT)
end

def post_process_for_file_v01(entity, file_path, batch_id, shipx_customer_id, config)
  storage_config = config[:storage]
  _dir_path = File.join(storage_config[:destination], dir_path_on_cloud(shipx_customer_id, entity))
  FileUtils.mkdir_p(_dir_path) unless File.exists?(_dir_path)
  file = FileUtils.cp(file_path, _dir_path)
  puts "Copied file to #{_dir_path}/"
  AnalyticsJob.sweep_batch(batch_id, AnalyticsJob::PURPOSE_UPSERT)
end

def file_path_on_cloud(shipx_customer_id, entity, batch_id)
  "#{dir_path_on_cloud(shipx_customer_id, entity)}/#{batch_id}"
end

def dir_path_on_cloud(shipx_customer_id, entity)
  t=Time.current
  "#{shipx_customer_id}/#{entity}/#{t.year}/#{t.month}/#{t.day}/#{t.hour}"
end


puts "**************************"
shipx_customer_id = ARGV[0]
config = Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym)
abort("ERROR: Shipx Company Id or configuration for shipx company not found") unless shipx_customer_id.present? && config.present?
for entity in config[:entities]
  loop do
    batch_id, jobs = AnalyticsJob.mark(shipx_customer_id.to_i, entity, config[:size])
    puts "Start Processing company_id: #{shipx_customer_id} entity: #{entity}, batch_id: #{batch_id}, size: #{jobs.size}"
    entity_info = Rails.application.config.dwh.entity_info[entity]
    abort("Error: Entity Info is not available") unless entity_info.present?
    entity_processor = entity_info[:entity_processor] 
    abort("Error: Entity Processor not available for #{entity}") unless entity_processor.present?
    entity_processor_class = Object.const_get(entity_processor)
    abort("Error: Entity Processor #{entity_processor} does not respond to list method") unless entity_processor_class.respond_to?(:list)
    file_path = File.join("tmp", batch_id)
    begin
      arr = entity_processor_class.send(:list, jobs, entity_info[:chunk_size])
      puts "Got #{arr.size} #{entity}; Job size was #{jobs.size}"
      break unless arr.present?
      save_arr_to_file(arr, file_path, config[:dwh_type])
      post_process(entity, file_path, batch_id, shipx_customer_id, config)
    rescue Exception => e
      puts "Exception while Processing company_id: #{shipx_customer_id} entity: #{entity}, batch_id: #{batch_id}, size: #{jobs.size} exception: #{e.message}"
      puts e.backtrace
      # skip the exception and continue with next batch. The jobs in this batch will be left in status marked
    ensure
      FileUtils.rm(file_path, force: true)
    end
    puts "End Processing company_id: #{shipx_customer_id} entity: #{entity}, batch_id: #{batch_id}, size: #{jobs.size}"
    break if jobs.size < 0.75 * config[:size]
  end
end
puts "**************************"
