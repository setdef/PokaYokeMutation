# frozen_string_literal: true

require "prism"
require_relative "unwrappable"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Holder
          KINDS = [
            Prism::AliasGlobalVariableNode,
            Prism::AliasMethodNode,
            Prism::AndNode,
            Prism::ArrayNode,
            Prism::BeginNode,
            Prism::BreakNode,
            Prism::CallAndWriteNode,
            Prism::CallNode,
            Prism::CallOperatorWriteNode,
            Prism::CallOrWriteNode,
            Prism::CaseMatchNode,
            Prism::CaseNode,
            Prism::ClassVariableAndWriteNode,
            Prism::ClassVariableOperatorWriteNode,
            Prism::ClassVariableOrWriteNode,
            Prism::ClassVariableReadNode,
            Prism::ConstantAndWriteNode,
            Prism::ConstantOperatorWriteNode,
            Prism::ConstantOrWriteNode,
            Prism::ConstantPathAndWriteNode,
            Prism::ConstantPathNode,
            Prism::ConstantPathOperatorWriteNode,
            Prism::ConstantPathOrWriteNode,
            Prism::ConstantPathWriteNode,
            Prism::ConstantReadNode,
            Prism::ConstantWriteNode,
            Prism::DefNode,
            Prism::DefinedNode,
            Prism::FalseNode,
            Prism::FloatNode,
            Prism::ForwardingSuperNode,
            Prism::GlobalVariableAndWriteNode,
            Prism::GlobalVariableOperatorWriteNode,
            Prism::GlobalVariableOrWriteNode,
            Prism::GlobalVariableReadNode,
            Prism::HashNode,
            Prism::IfNode,
            Prism::ImaginaryNode,
            Prism::IndexAndWriteNode,
            Prism::IndexOperatorWriteNode,
            Prism::IndexOrWriteNode,
            Prism::InstanceVariableAndWriteNode,
            Prism::InstanceVariableOperatorWriteNode,
            Prism::InstanceVariableOrWriteNode,
            Prism::InstanceVariableReadNode,
            Prism::IntegerNode,
            Prism::InterpolatedRegularExpressionNode,
            Prism::InterpolatedStringNode,
            Prism::InterpolatedSymbolNode,
            Prism::LambdaNode,
            Prism::LocalVariableAndWriteNode,
            Prism::LocalVariableOperatorWriteNode,
            Prism::LocalVariableOrWriteNode,
            Prism::LocalVariableReadNode,
            Prism::LocalVariableWriteNode,
            Prism::MatchPredicateNode,
            Prism::MatchRequiredNode,
            Prism::MatchWriteNode,
            Prism::MultiWriteNode,
            Prism::NextNode,
            Prism::NilNode,
            Prism::OrNode,
            Prism::ParenthesesNode,
            Prism::PostExecutionNode,
            Prism::RangeNode,
            Prism::RationalNode,
            Prism::RedoNode,
            Prism::RegularExpressionNode,
            Prism::RetryNode,
            Prism::ReturnNode,
            Prism::SelfNode,
            Prism::SourceFileNode,
            Prism::SourceLineNode,
            Prism::StringNode,
            Prism::SuperNode,
            Prism::SymbolNode,
            Prism::TrueNode,
            Prism::UndefNode,
            Prism::UnlessNode,
            Prism::UntilNode,
            Prism::WhileNode,
            Prism::XStringNode,
            Prism::YieldNode,
          ].freeze
          private_constant(:KINDS)

          def self.holds?(node, parent, grandparent)
            KINDS.include?(node.class) && !Unwrappable.at?(node, parent, grandparent)
          end
        end
      end
    end
  end
end
