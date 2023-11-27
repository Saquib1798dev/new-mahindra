# Expected to be invoked as part of transaction
# Till transaction is complete another thread cannot make the insert with same type & key
# So it works as a semaphore while create/update
module Semaphorizer
  def self.included(base)
    base.send :extend, ClassMethods
  end

  module ClassMethods
    def semaphore_on(fields, options)
      return if fields.blank?
      fields = [fields].compact unless fields.is_a?(Array)
      options = {} unless options.present?
      name = options[:name].presence || fields.map(&:to_s).join("_and_")
      sem_type = self.name.underscore + "_" + name.to_s
  
      define_method "semaphore_lock_for_#{sem_type}" do
        begin
          return if options[:if].present? && options[:if].call(self).blank?
          uniq_str = Digest::MD5.hexdigest(fields.map { |k| [k, send(k)] }.to_s)
          CustomSemaphore.transaction do
            rec = CustomSemaphore.create!(sem_type: sem_type, sem_key: uniq_str)
            rec.try(:destroy)
          end
        rescue ActiveRecord::RecordNotUnique
          self.errors.add(:base, "#{sem_type.humanize} must be unique") #The second insert will wait for previous thread to complete. So this is just a catch all
        end
      end
  
      self.before_validation("semaphore_lock_for_#{sem_type}")
      sem_type
    end
  end

  def self.semaphore_for!(sem_type, data)
    sem_type = sem_type.to_s.underscore
    uniq_str = Digest::MD5.hexdigest(data.to_s.downcase)
    begin
      CustomSemaphore.transaction do
        rec = CustomSemaphore.create!(sem_type: sem_type, sem_key: uniq_str)
        rec.try(:destroy)
        true
      end
    rescue => e
      raise ShipxException.new("Unable to get semaphore for #{data} -- #{e.message}", self) 
    end
  end
end
