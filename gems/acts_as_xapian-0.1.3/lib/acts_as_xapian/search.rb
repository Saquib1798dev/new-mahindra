module ActsAsXapian
  # Search for a query string, returns an array of search results
  class Search < QueryBase
    # Frozen constants for query parsing flags
    PARSE_QUERY_FLAGS = [
      Xapian::QueryParser::FLAG_BOOLEAN,
      Xapian::QueryParser::FLAG_PHRASE,
      Xapian::QueryParser::FLAG_LOVEHATE,
      Xapian::QueryParser::FLAG_WILDCARD,
      Xapian::QueryParser::FLAG_SPELLING_CORRECTION
    ].freeze

    # Attributes with proper ruby naming
    attr_reader :query_string, :models

    # Improved initialization with better type checking and default options
    # @param model_classes [Array, Class, String] Models to search
    # @param query_string [String] Search query
    # @param options [Hash] Search configuration options
    def initialize(model_classes, query_string, options = {})
      # Normalize model classes to an array of constantized classes
      @models = Array(model_classes).map do |model_class|
        model_class.is_a?(String) ? model_class.constantize : model_class
      end

      # Validate model classes
      validate_model_classes!

      # Store query string
      @query_string = query_string.to_s.strip

      # Initialize Xapian database with models
      initialize_db(@models)

      # Construct model and user queries
      model_query = build_model_query
      user_query = build_user_query
      Rails.logger.info("------------------------- XXXXX--------- inside-gem-saquib #{model_query}")
      # Combine queries
      self.query = Xapian::Query.new(Xapian::Query::OP_AND, model_query, user_query)

      # Initialize query settings
      initialize_query(options)
    end

    # Extract words for highlighting, with improved sanitization
    # @return [Array<String>] Words to highlight
    def words_to_highlight
      @words_to_highlight ||= begin
        query_string
          .gsub(/[^\w\s:]/, ' ')  # Remove non-word characters except colon
          .split
          .reject { |word| word.match?(/^(AND|NOT|OR|XOR)$/i) }
          .uniq
      end
    end

    # Generates a log-friendly description of the search
    # @return [String] Search description
    def log_description
      "Xapian Search: '#{query_string}' in #{models.map(&:name).join(', ')}"
    end

    private

    # Validate that all provided model classes are actual classes
    def validate_model_classes!
      invalid_models = @models.reject { |model| model.is_a?(Class) }
      raise ArgumentError, "Invalid model classes: #{invalid_models.inspect}" if invalid_models.any?
    end

    # Build a query for matching model types
    # @return [Xapian::Query] Model type query
    def build_model_query
      Xapian::Query.new(
        Xapian::Query::OP_OR,
        @models.map { |mc| "M#{mc}" }
      )
    end

    # Build a query from user input
    # @return [Xapian::Query] User query
    def build_user_query
      @index.query_parser.parse_query(
        query_string,
        PARSE_QUERY_FLAGS.reduce(:|)  # Bitwise OR of all flags
      )
    end
  end
end
