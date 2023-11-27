class AddVerificationAttemptedToAttachment < ActiveRecord::Migration
  def self.up
    add_column :attachments, :verification_attempted, :boolean, default: false  unless column_exists?(:attachments, :verification_attempted)
  end

  def self.down
    remove_column :attachments, :verification_attempted if column_exists?(:attachments, :verification_attempted)
  end
end
