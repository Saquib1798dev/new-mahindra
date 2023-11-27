#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")


VER_AZURE_DB_V01="azure_db_v0.1"
VER_REDSHIFT_V01="redshift_v0.1"
VER_FILE_V01="file_v0.1"

def process_delete_for_azure_db_v01(ids, config, dwh_table, id_field, local_file_path, cloud_file_path)
  # Store file on Azure
  blob_client = Azure::Storage::Blob::BlobService.create(
    storage_account_name: config[:storage][:account_name], 
    storage_access_key: config[:storage][:access_key]
  )
  container_name = config[:storage][:bucket]
  blob_client.create_block_blob(container_name, cloud_file_path, IO.binread(File.expand_path(local_file_path)))
  puts "Copied #{local_file_path} to Azure #{container_name} #{cloud_file_path}"

  # Delete from Azure DB
  client = SqlServerDB.new config[:db]
  delete_stmt = "DELETE FROM #{config[:schema_name]}.#{dwh_table} where #{id_field} in (#{ids.join(',')})"
  res = client.execute(delete_stmt)
  puts "Deleted #{res.do} records"
  client.close
end

def process_delete_for_redshift_v01(ids, config, dwh_table, id_field, local_file_path, cloud_file_path)
  # Store on S3
  storage_config = config[:storage]
  client =  Fog::Storage.new(provider: 'AWS', region: storage_config[:region], aws_access_key_id: storage_config[:access_key], aws_secret_access_key: storage_config[:secret_key])
  bucket = storage_config[:bucket]
  directory = client.directories.new(key: bucket)
  file = directory.files.create(key: cloud_file_path, body: File.open(File.expand_path(local_file_path)))
  puts "Copied #{local_file_path} to S3 #{bucket} #{cloud_file_path}"

  # Remove from Redshift
  client = RedshiftDB.new(config[:db])
  delete_stmt = "DELETE FROM #{dwh_table} where #{id_field} in (#{ids.join(',')})"
  result = client.execute_and_close(delete_stmt)
  puts "Deleted #{result.cmd_tuples} records"
end

def process_delete_for_file_v01(ids, config, dwh_table, id_field, local_file_path, cloud_file_path)
  # Store on file folder
  storage_config = config[:storage]
  _dir_path = File.dirname(File.join(storage_config[:destination], cloud_file_path))
  FileUtils.mkdir_p(_dir_path) unless File.exists?(_dir_path)
  file = FileUtils.cp(local_file_path, _dir_path)
  puts "Copied file to #{_dir_path}/"

  #No DB to delete
end

def save_ids_to_file(ids, file_path)
  File.open(file_path, 'w') do |file|
    file.puts(ids.join("\n"))
  end
  puts "Saved file to #{File.expand_path(file_path)}"
end

def file_path_on_cloud(shipx_customer_id, entity, batch_id)
  "#{delete_dir_path_on_cloud(shipx_customer_id, entity)}/#{batch_id}"
end

def delete_dir_path_on_cloud(shipx_customer_id, entity)
  t=Time.current
  "#{shipx_customer_id}/delete/#{entity}/#{t.year}/#{t.month}/#{t.day}/#{t.hour}"
end

puts "**************************"
shipx_customer_id = ARGV[0]
config = Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym)
abort("ERROR: Shipx Company Id or configuration for shipx company not found") unless shipx_customer_id.present? && config.present?
for entity in config[:entities_for_delete]
  loop do
    batch_id, jobs = AnalyticsJob.mark_for_delete(shipx_customer_id.to_i, entity, config[:size])
    puts "Start Processing company_id: #{shipx_customer_id} entity: #{entity}, batch_id: #{batch_id}, size: #{jobs.size}"
    break unless jobs.size > 0
    entity_info =   Rails.application.config.dwh.entity_info[entity]
    dwh_table = entity_info[:table_name]
    id_field =  entity_info[:id_field]
    abort("Error: Table Name not available for #{entity}") unless dwh_table.present?
    ids=jobs.keys

    local_file_path = File.join("tmp", batch_id)
    cloud_file_path = file_path_on_cloud(shipx_customer_id, entity, batch_id)

    begin
      save_ids_to_file(ids, local_file_path)
      case config[:dwh_type]
      when VER_AZURE_DB_V01
        process_delete_for_azure_db_v01(ids, config, dwh_table, id_field, local_file_path, cloud_file_path)
      when VER_REDSHIFT_V01
        process_delete_for_redshift_v01(ids, config, dwh_table, id_field, local_file_path, cloud_file_path)
      when VER_FILE_V01
        process_delete_for_file_v01(ids, config, dwh_table, id_field, local_file_path, cloud_file_path)
      end
      puts "Sweeping batch id #{batch_id}"
      AnalyticsJob.sweep_batch_for_delete(batch_id)
    rescue Exception => e
      puts "Exception while Processing delete for company_id: #{shipx_customer_id} entity: #{entity}, batch_id: #{batch_id}, size: #{jobs.size} exception: #{e.message}"
      puts e.backtrace
    ensure
      FileUtils.rm(local_file_path, force: true)
    end

    break if jobs.size < 0.75 * config[:size]
  end
end
puts "**************************"
