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
  not_found_additional_records = Delayed::Job.where("last_error like '%ActiveRecord::RecordNotFound%'")
  combined_records = Delayed::Job.where('id IN (?) OR id IN (?) OR id IN(?) OR id IN(?)',
  source_records.pluck(:id), additional_records.pluck(:id), new_additional_records.pluck(:id), not_found_additional_records.pluck(:id))

  duplicate_ids = combined_records_ids.group_by { |id| id }.select { |_, ids| ids.size > 1 }.keys
  Rails.logger.info("Combined ids DelayedJob records: count is: #{combined_records_ids.count}")
  Rails.logger.info("Duplicate ids DelayedJob records: #{duplicate_ids}, count is: #{duplicate_ids.count}")

  Delayed::Job.where(id: combined_records_ids).find_in_batches(batch_size: 1000) do |group|
    group.each do |job|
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
  end
  Rails.logger.info("Deleting #{combined_records_ids.count} records from delayed jobs table")
  combined_records_ids.in_groups_of(1000, false).each do |group|
    Delayed::Job.where(id: group).delete_all
  end
end

Rails.logger.info "END deleted old delayed jobs at #{Time.current}"