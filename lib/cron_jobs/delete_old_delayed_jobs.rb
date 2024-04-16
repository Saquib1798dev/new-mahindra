require_relative '../../config/environment'
require 'logger'

def default_settings
  YAML.load_file("config/shipx_config.yml").presence || {}
end

Rails.logger.info '**************************'
Rails.logger.info "Start deleted old delayed jobs at: #{Time.current}"
Rails.logger.info "Setting for attempts delayed jobs: #{default_settings[:delayed_job_attempts]}"

# Start a transaction
ActiveRecord::Base.transaction do
  source_records = Delayed::Job.where('attempts >= ?', default_settings[:delayed_job_attempts])

  source_records.each do |job|
    destination_record = ArchiveDelayedJob.new(
      priority: job.priority,
      attempts: job.attempts,
      handler: job.handler,
      last_error: job.last_error,
      run_at: job.run_at,
      locked_at: job.locked_at,
      failed_at: job.failed_at,
      locked_by: job.locked_by,
      created_at: job.created_at,
      updated_at: job.updated_at,
      queue: job.queue,
      shipx_time_zone: job.shipx_time_zone
    )

    destination_record.save(validate: false) # Save the record in the destination table
    Rails.logger.info("Saving record to ArchiveDelayedJob table: #{destination_record.inspect}")
  end

  Rails.logger.info("Deleting #{source_records.count} records from delayed jobs table")
  source_records.destroy_all
end

Rails.logger.info "END deleted old delayed jobs at #{Time.current}"