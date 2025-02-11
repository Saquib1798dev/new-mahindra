class ApplicationRecord < ActiveRecord::Base
    self.abstract_class = true
    include WithScopeConcern
  end