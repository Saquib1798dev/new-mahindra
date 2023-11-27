class RemoveContractRevisionRequired < ActiveRecord::Migration
  def change
  	EventMasterRecord.where(name: 'REVISION_REQUIRED', entity_type: 'Contract').delete_all
    NotificationMasterRecord.where(name: 'Contract.RevisionRequired').delete_all
  end
end
