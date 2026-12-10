# frozen_string_literal: true

require "fiddle/import"
require_relative("windows_functions")

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        class JobObjects
          module Types
            HANDLE = Fiddle::TYPE_INTPTR_T
            BOOL = Fiddle::TYPE_INT
            DWORD = Fiddle::TYPE_INT
            public_constant(:HANDLE, :BOOL, :DWORD)
          end

          module Functions
            ARGUMENTS = {
              CreateJobObjectW: [Types::HANDLE, Types::HANDLE],
              SetInformationJobObject: [Types::HANDLE, Types::DWORD, Fiddle::TYPE_VOIDP, Types::DWORD],
              AssignProcessToJobObject: [Types::HANDLE, Types::HANDLE],
            }.freeze
            RESULTS = {
              CreateJobObjectW: Types::HANDLE,
              SetInformationJobObject: Types::BOOL,
              AssignProcessToJobObject: Types::BOOL,
              GetCurrentProcess: Types::HANDLE,
            }.freeze
            OPEN = WindowsFunctions.of(ARGUMENTS, RESULTS)
            public_constant(:ARGUMENTS, :RESULTS, :OPEN)
          end

          module Layouts
            extend Fiddle::Importer

            EXTENDED_LIMITS = 9
            KILL_ON_JOB_CLOSE = 0x2000
            LIMITS = struct(
              [
                "long long per_process_user_time_limit",
                "long long per_job_user_time_limit",
                "unsigned int limit_flags",
                "size_t minimum_working_set_size",
                "size_t maximum_working_set_size",
                "unsigned int active_process_limit",
                "uintptr_t affinity",
                "unsigned int priority_class",
                "unsigned int scheduling_class",
                "unsigned long long io_counters[6]",
                "size_t process_memory_limit",
                "size_t job_memory_limit",
                "size_t peak_process_memory_used",
                "size_t peak_job_memory_used",
              ]
            )
            public_constant(:EXTENDED_LIMITS, :KILL_ON_JOB_CLOSE, :LIMITS)

            def self.kill_on_close
              # Fiddle zeroes what it allocates, so every other limit is off.
              limits = LIMITS.malloc(Fiddle::RUBY_FREE)
              limits.limit_flags = KILL_ON_JOB_CLOSE
              limits
            end
          end

          LAST_ERROR = -> { Fiddle.win32_last_error }
          private_constant(:Types, :Functions, :Layouts, :LAST_ERROR)

          def initialize(function = Functions::OPEN, last_error = LAST_ERROR)
            @function = function
            @last_error = last_error
          end

          def create_job
            call(:CreateJobObjectW, [0, 0])
          end

          def kill_on_close(job)
            limits = Layouts.kill_on_close
            call(:SetInformationJobObject, [job, Layouts::EXTENDED_LIMITS, limits.to_ptr, Layouts::LIMITS.size])
          end

          def assign_this_process(job)
            call(:AssignProcessToJobObject, [job, call(:GetCurrentProcess)])
          end

          def last_error
            @last_error.call
          end

          private def call(name, arguments = [])
            @function.call(name).call(*arguments)
          end
        end
      end
    end
  end
end
