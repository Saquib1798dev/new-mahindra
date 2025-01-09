# acts_as_xapian/lib/acts_as_xapian.rb
# Updated for Rails 5.0.7 compatibility

begin
  require 'xapian'
  $acts_as_xapian_bindings_available = true
rescue LoadError
  Rails.logger.warn("acts_as_xapian: No Ruby bindings for Xapian installed")
  $acts_as_xapian_bindings_available = false
end

module ActsAsXapian
  # Custom error for Xapian binding errors
  class NoXapianRubyBindingsError < StandardError; end

  # Lightweight AR model for tracking Xapian jobs
  class ActsAsXapianJob < ActiveRecord::Base
    validates :model, :model_id, :action, presence: true
  end

  # Module-level methods and configuration
  module_function

  def bindings_available
    $acts_as_xapian_bindings_available
  end

  # Core extension methods for ActiveRecord models
  module ActsMethods
    # Primary method to add Xapian indexing to a model
    def acts_as_xapian(options)
      return unless ActsAsXapian.bindings_available

      # Include necessary modules
      include InstanceMethods
      extend ClassMethods

      # Default boost method if not defined
      define_method(:xapian_boost) { |term_type, _term| 1 } unless method_defined?(:xapian_boost)

      # Extend associations with Xapian-aware proxies
      setup_xapian_associations

      # Store Xapian-specific options
      class_attribute :xapian_options
      self.xapian_options = options

      # Initialize indexing
      ActsAsXapian::Index.init(name, options)

      # Add callback hooks
      after_commit :xapian_mark_needs_index
      after_destroy :xapian_mark_needs_destroy
    end

    private

    def setup_xapian_associations
      reflections.each_value do |reflection|
        next unless valid_xapian_association?(reflection)

        reflection.options[:extend] ||= []
        reflection.options[:extend] << ProxyFinder unless reflection.options[:extend].include?(ProxyFinder)
      end
    end

    def valid_xapian_association?(reflection)
      reflection.klass.respond_to?(:xapian?) &&
        reflection.klass.xapian? &&
        %i[has_many has_and_belongs_to_many].include?(reflection.macro)
    end
  end

  # Class-level methods for Xapian-enabled models
  module ClassMethods
    # Find records using Xapian search
    def find_with_xapian(search_term, options = {})
      search_with_xapian(search_term, options).results.map { |result| result[:model] }
    end

    # Create a Xapian search for the model
    def search_with_xapian(search_term, options = {})
      ActsAsXapian::Search.new([self], search_term, options)
    end

    # Scope for Xapian-based queries
    #this was updated code removed
    # def with_xapian_scope(ids)
    #   Rails.logger.info("===================with_xapian_scope: #{ids} ======= inside the method" )
      
    #   # Use Rails 5 compatible chaining
    #   where(id: ids)
    #     .includes(xapian_options.fetch(:eager_load, []))
    #     .yield_self { |scope| block_given? ? yield(scope) : scope }
    # end
    def with_xapian_scope(ids)
      Rails.logger.info("this is value of ids from with_xapian_scope ---------------#{ids}-----------")
      Rails.logger.info("this is value of self----------------#{self}----primary key----#{self.primary_key}")
      scope = where("#{self.table_name}.#{self.primary_key}" => ids)
      Rails.logger.info("this is value of self below scope----------------#{self}----primary key----#{self.primary_key}")
      scope = scope.includes(self.xapian_options[:eager_load]) if self.xapian_options[:eager_load]
      Rails.logger.info("before yield----------------#{self}----primary key----#{self.primary_key}")
      yield(scope)
      Rails.logger.info("after yield----------------#{scope}----primary key----")
    end

    # Check if model has Xapian capabilities
    def xapian?
      included_modules.include?(InstanceMethods)
    end
  end

  # Instance-level methods for Xapian indexing
  module InstanceMethods
    # Generate a unique document term for Xapian
    def xapian_document_term
      "#{self.class}-#{id}"
    end

    # Convert model attribute to Xapian-compatible value
    def xapian_value(field, type = nil)
      value = respond_to?(field) ? public_send(field) : self[field]

      case type
      when :date
        validate_date(value)
      when :boolean
        value.present?
      when :number
        value.nil? ? '' : Xapian::sortable_serialise(value.to_f)
      else
        value.to_s
      end
    end

    # Index the current record in Xapian
    def xapian_index
      # Conditional indexing based on model configuration
      if xapian_options[:if]&.then { |condition| !xapian_value(condition, :boolean) }
        xapian_destroy
        return
      end

      doc = Xapian::Document.new
      WriteableIndex.term_generator.document = doc
      doc.data = xapian_document_term

      # Add identifying terms
      doc.add_term("M#{self.class}")
      doc.add_term("I#{doc.data}")

      # Add indexed content
      add_xapian_terms(doc)
      WriteableIndex.replace_document("I#{doc.data}", doc)
    end

    # Remove document from Xapian index
    def xapian_destroy
      WriteableIndex.delete_document("I#{xapian_document_term}")
    end

    # Mark record for Xapian indexing after save
    def xapian_mark_needs_index
      enqueue_xapian_job('update')
    end

    # Mark record for Xapian deletion after destroy
    def xapian_mark_needs_destroy
      enqueue_xapian_job('destroy')
    end

    private

    # Validate and format date values
    def validate_date(value)
      raise ArgumentError, "Invalid date type: #{value.class}" unless value.is_a?(Time) || value.is_a?(Date)
      value.to_time.utc.strftime('%Y%m%d')
    end

    # Add various types of terms to Xapian document
    def add_xapian_terms(doc)
      # Index terms
      xapian_options[:terms]&.each do |term|
        WriteableIndex.term_generator.increase_termpos
        WriteableIndex.term_generator.index_text(
          xapian_value(term[0]),
          xapian_boost(:term, term[0]),
          term[1]
        )
      end

      # Add value terms
      xapian_options[:values]&.each do |value|
        doc.add_value(value[1], xapian_value(value[0], value[3]))
      end

      # Index text fields
      xapian_options[:texts]&.each do |text|
        WriteableIndex.term_generator.increase_termpos
        WriteableIndex.term_generator.index_text(
          xapian_value(text),
          xapian_boost(:text, text)
        )
      end
    end

    # Enqueue Xapian indexing job
    # def enqueue_xapian_job(action)
    #   ActsAsXapianJob.transaction do
    #     # Use Rails 5 compatible query methods
    #     ActsAsXapianJob
    #       .where(model: self.class.base_class.name, model_id: id)
    #       .delete_all

    #     ActsAsXapianJob.create!(
    #       model: self.class.base_class.name,
    #       model_id: id,
    #       action: action
    #     )
    #   end
    # end

    def enqueue_xapian_job(action)
      Rails.logger.info "Starting enqueue_xapian_job for model: #{self.class.base_class.name}, model_id: #{id}, action: #{action}"
    
      ActsAsXapianJob.transaction do
        Rails.logger.info "Deleting existing Xapian job records for model: #{self.class.base_class.name}, model_id: #{id}"
    
        # Use Rails 5 compatible query methods
        ActsAsXapianJob
          .where(model: self.class.base_class.name, model_id: id)
          .delete_all
    
        Rails.logger.info "Creating new Xapian job record for model: #{self.class.base_class.name}, model_id: #{id}, action: #{action}"
    
        ActsAsXapianJob.create!(
          model: self.class.base_class.name,
          model_id: id,
          action: action
        )
    
        Rails.logger.info "Successfully created Xapian job for model: #{self.class.base_class.name}, model_id: #{id}, action: #{action}"
      end
    rescue => e
      Rails.logger.error "Error in enqueue_xapian_job for model: #{self.class.base_class.name}, model_id: #{id}. Error: #{e.message}"
      raise
    end
    
  end

  # Proxy finder for associations with Xapian search
  module ProxyFinder
    def find_with_xapian(search_term, options = {})
      search_with_xapian(search_term, options).results.map { |result| result[:model] }
    end

    def search_with_xapian(search_term, options = {})
      ActsAsXapian::Search.new(
        [proxy_association.klass],
        "#{proxy_association.reflection.foreign_key}:#{proxy_association.owner.id} #{search_term}",
        options
      )
    end
  end
end

# Extend ActiveRecord with Xapian methods
ActiveRecord::Base.extend ActsAsXapian::ActsMethods
