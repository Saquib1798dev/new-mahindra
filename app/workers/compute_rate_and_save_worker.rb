class ComputeRateAndSaveWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(chargeable_type, chargeable_id)
    chargeable_class = find_chargeable_class(chargeable_type)
    return unless chargeable_class

    chargeable = find_chargeable(chargeable_class, chargeable_id)
    return unless chargeable

    compute_and_save_rate(chargeable)
  end

  private

  def find_chargeable_class(chargeable_type)
    chargeable_class = chargeable_type.constantize
  rescue NameError
    log_error("Invalid chargeable type #{chargeable_type}")
    nil
  end

  def find_chargeable(chargeable_class, chargeable_id)
    chargeable_class.find_by(id: chargeable_id)
  end

  def compute_and_save_rate(chargeable)
    chargeable.compute_rate_and_save
  rescue StandardError => e
    log_error("Failed to compute and save rate for chargeable ID #{chargeable.id}: #{e.message}")
  end

  def log_warning(message)
    Rails.logger.warn message
  end

  def log_error(message)
    Rails.logger.error message
  end
end
