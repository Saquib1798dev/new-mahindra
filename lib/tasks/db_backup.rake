require 'find'
#require 'ftools'
require 'aws/s3'

namespace :db do
  desc "Backup the database to a file. Options: Rails.env=production MAX=20" 
  task :backup => [:environment] do
    AWS::S3::Base.establish_connection!(:access_key_id => 'AKIAIZAVJQWDCMTK3MYA', :secret_access_key => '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')
    BUCKET = 'shipx-db-backup'

    datestamp = Time.current.strftime("%Y-%m-%d_%H-%M-%S")
    base_path = ENV["Rails.root.to_s"] || "."
    file_name = "#{Rails.env}_dump-#{datestamp}.sql.gz"
    backup_file = File.join(base_path, "tmp", file_name)
    db_config = ActiveRecord::Base.configurations[Rails.env]
    sh "mysqldump -u #{db_config['username']} -p#{db_config['password']} -Q --add-drop-table -O add-locks=FALSE -O lock-tables=FALSE #{db_config['database']} | gzip -c > #{backup_file}"
    AWS::S3::S3Object.store(file_name, open(backup_file), BUCKET)
    puts "Created backup: #{file_name}"
    FileUtils.rm_rf(backup_file)

    bucket = AWS::S3::Bucket.find(BUCKET)
    all_backups = bucket.objects.select { |f| f.key.match(/^#{Rails.env}_dump/) }.sort { |a,b| a.key <=> b.key }.reverse
    max_backups = ENV["MAX"].to_i || 20
    unwanted_backups = all_backups[max_backups..-1] || []
    for unwanted_backup in unwanted_backups
      unwanted_backup.delete
      puts "deleted #{unwanted_backup.key}"
    end
    puts "Deleted #{unwanted_backups.length} backups, #{all_backups.length - unwanted_backups.length} backups available" 
  end
end
