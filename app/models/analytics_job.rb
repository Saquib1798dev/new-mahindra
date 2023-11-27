class AnalyticsJob < ActiveRecord::Base
  OPEN = 'o'
  MARK = 'm'
  SWEEP = 'p'
  DELETE_OPEN = 'd'
  DELETE_MARK = 'n'
  DELETE_SWEEP = 'q'
  PURPOSE_DELETE = "delete"
  PURPOSE_UPSERT = "upsert"
  LIMIT = 5000
  DEFAULT = 200
  belongs_to    :shipx_cust,  class_name: 'Company'
  belongs_to    :entity,      polymorphic: true

  ### Updates first limit number of rows with batch_id and status to MARK and returns those entity_ids for those records  along with batch_id
  def self.mark(shipx_cust_id, true_entity, size=DEFAULT, batch_id=nil, purpose=PURPOSE_UPSERT)
    size = size.to_i 
    size = DEFAULT if size <= 0
    size =  LIMIT if size > LIMIT
    batch_id = SecureRandom.uuid unless batch_id.present?
    open, mark = purpose == PURPOSE_DELETE ? [DELETE_OPEN, DELETE_MARK] : [OPEN, MARK]
    logger.info("Analytics Starting Marking- Shipx_customer_id: #{shipx_cust_id.to_s}, True_entity: #{true_entity.to_s}, batch_id: #{batch_id.to_s}, size: #{size.to_s}")
    ajobs = AnalyticsJob.select('entity_id, max(id) as id, min(id) as min_id').where(shipx_cust_id: shipx_cust_id, true_entity_type: true_entity)
    ajobs = ajobs.where('status = ? or (status = ? and updated_at < DATE_SUB(UTC_TIMESTAMP() , INTERVAL 30 MINUTE))', open, mark) unless purpose == PURPOSE_DELETE
    ajobs = ajobs.where('(status = ? and updated_at < DATE_SUB(UTC_TIMESTAMP(), INTERVAL 15 MINUTE)) or (status = ? and updated_at < DATE_SUB(UTC_TIMESTAMP() , INTERVAL 30 MINUTE))', open, mark) if purpose == PURPOSE_DELETE
    ajobs = ajobs.group(:entity_Id).order(3).limit(size).index_by(&:entity_id)
    
    if ajobs.present?
      # Adding max_job_id to remove any jobs that was inserted after select. Should not be really necessary. Will review later and remove it.
      # This may also hurt query perfomance as index usage may change.
      max_job_id = ajobs.max_by{|k,v| v.id}[1].id
      entity_ids = ajobs.keys
      update = AnalyticsJob.where(shipx_cust_id: shipx_cust_id, true_entity_type: true_entity, entity_id: entity_ids, status: [open, mark])
      update = update.where('id <= ?' , max_job_id)
      update.update_all(batch_id: batch_id, status: mark, updated_at: DateTime.now)
    end
    return batch_id, ajobs
  end

  def self.mark_for_delete(shipx_cust_id, true_entity, size=DEFAULT, batch_id=nil)
    self.mark(shipx_cust_id, true_entity, size, batch_id, PURPOSE_DELETE)
  end

  def self.sweep_batch(batch_ids, purpose=PURPOSE_UPSERT)
    logger.info('batch_ids = ' + batch_ids.to_s)
    return if batch_ids == nil
    ### Removing duplicates, null 
    batch_ids = [batch_ids].flatten.uniq.compact
    logger.info('batch_ids = ' + batch_ids.to_s)
    sweep = purpose == PURPOSE_DELETE ? DELETE_SWEEP : SWEEP
    AnalyticsJob.where(batch_id: batch_ids).update_all(status: sweep, updated_at: DateTime.now)
  end

  def self.sweep_batch_for_delete(batch_ids)
    sweep_batch(batch_ids, PURPOSE_DELETE)
  end

end

# == Schema Information
#
# Table name: analytics_jobs
#
#  id               :integer          not null, primary key
#  entity_id        :integer          not null
#  entity_type      :string(255)      not null
#  shipx_cust_id    :integer          not null
#  status           :string(1)        default("o"), not null
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  true_entity_type :string(50)
#  batch_id         :string(40)
#
# Indexes
#
#  idx_analytics_jobs_on_entity                               (entity_type,entity_id)
#  idx_anlaytics_jobs_cust_id_t_entity_type_status_entity_id  (shipx_cust_id,true_entity_type,status,entity_id)
#  index_analytics_jobs_on_batch_id                           (batch_id)
#
