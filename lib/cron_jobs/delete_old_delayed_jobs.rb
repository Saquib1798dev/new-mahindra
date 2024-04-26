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
  additional_records = Delayed::Job.where('created_at < ?', 60.days.ago).where('attempts = 0')
  new_additional_records = Delayed::Job.where('failed_at IS NOT NULL').where('run_at < ?', 30.days.ago)

  combined_records = Delayed::Job.where('id IN (?) OR id IN (?) OR id IN(?)',
  source_records.pluck(:id), additional_records.pluck(:id), new_additional_records.pluck(:id))

  combined_records.each do |job|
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

  Rails.logger.info("Deleting #{combined_records.count} records from delayed jobs table")
  combined_records.find_each(batch_size: 1000) do |record|
    record.destroy
  end
end

Rails.logger.info "END deleted old delayed jobs at #{Time.current}"
























# # Retrieve records where attempts are greater than or equal to 5
# source_records = Delayed::Job.where('attempts >= ?', 5)

# # Retrieve records where attempts are equal to 0 and created more than 60 days ago
# additional_records = Delayed::Job.where('created_at < ?', 60.days.ago).where(attempts: 0)

# # Combine both sets of records using a single SQL query with OR conditions
# combined_records = Delayed::Job.where('id IN (?) OR id IN (?)',
#   source_records.pluck(:id), additional_records.pluck(:id)
# )

# # Now `combined_records` contains records that match either condition
