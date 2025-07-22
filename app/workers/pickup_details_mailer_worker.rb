# app/workers/pickup_details_mailer_worker.rb
class PickupDetailsMailerWorker
  include Sidekiq::Worker
  sidekiq_options queue: :mailer   # change if you have a dedicated :mailers queue

  def perform(user_id, challan_id, manifest_id)
    user     = User.find_by(id: user_id)
    challan  = Challan.find_by(id: challan_id)
    manifest = Manifest.find_by(id: manifest_id)

    unless user && challan && manifest
      Rails.logger.warn(
        "PickupDetailsMailerWorker: record not found " \
        "(user: #{user_id.inspect}, challan: #{challan_id.inspect}, manifest: #{manifest_id.inspect})"
      )
      return
    end

    NotificationMailer
      .pickup_details_for_user(user, challan, manifest)
      .deliver_now
  end
end
