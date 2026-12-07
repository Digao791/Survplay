with Ada.Containers.Ordered_Maps;
with Ada.Real_Time;
with Experience;
with Interfaces.C;
with Survival; use Survival;

package Training_Metrics is

   subtype Counter is Long_Long_Integer
      range 0 .. Long_Long_Integer'Last;

   type Action_Counts is Array(Action) of Counter;

   type Statistics is record

      -- Q-Table metrics
      Unique_States        : Counter := 0;
      Total_Visits         : Counter := 0;
      New_States           : Counter := 0;
      Revisited_States     : Counter := 0;
      Cross_Episode_Visits : Counter := 0;
      Unique_State_Actions : Counter := 0;

      Action_Visits : Action_Counts := (others => 0);

      --Learning Metrics
      Exploration_Rate   : Counter := 0;
      Exploration_Count  : Counter := 0;
      Exploitation_Count : Counter := 0;

      Total_TD_Error : Long_Float := 0.0;
      Max_TD_Error   : Float := 0.0;

      -- Game Metrics
      Episodes :  Counter  := 0;
      Wins     :  Counter  := 0;
      Deaths   :  Counter  := 0;
      Total_Ticks :  Counter  := 0;
      Total_Days  :  Counter  := 0;
      Total_Reward   :  Long_Long_Integer  := 0;
      Best_Reward :  Integer  := 0;

      -- Current Reporting Intervals
      Interval_Episodes : Counter   := 0;
      Interval_Wins  :  Counter  := 0;

   end record;

   type Monitor is private;
   procedure Initialize(Data : in out Monitor);

   procedure Record_Step 
      (Data : in out Monitor;
       Episode : Positive;
       Key  :  Natural;
       Choice  : Action;
       Is_Exploring  : Boolean;
       TD_Error   :  Float);

   procedure Record_Episode
      (Data :  in out Monitor;
       Outcome : Run_Status;
       End_Day:  Positive;
       Reward  : Integer;
       Exploration_Rate : Float);

   procedure Reset_Interval
      (Data : in out Monitor);

   function Snapshot
      (Data : Monitor) return Statistics;

   function Reuse_Rate
      (Data : Monitor) return Float;

   function Cross_Episode_Reuse_Rate
     (Data : Monitor) return Float;

   function Average_Visits
     (Data : Monitor) return Float;

   function Average_TD_Error
     (Data : Monitor) return Float;

   function Win_Rate
     (Data : Monitor) return Float;

   function Recent_Win_Rate
     (Data : Monitor) return Float;

   function Average_Survival
     (Data : Monitor) return Float;

   function Average_Reward
     (Data : Monitor) return Float;

   function Elapsed_Seconds
     (Data : Monitor) return Duration;

   function Episodes_Per_Second
     (Data : Monitor) return Float;

   function Ticks_Per_Second
     (Data : Monitor) return Float;

   private

   type State_History is record
      First_Episode : Positive;
      Visits        : Counter := 0;
      Actions       : Action_Counts := (others => 0);
   end record;

   package History_Maps is new Ada.Containers.Ordered_Maps
      (Key_Type => Natural, Element_Type => State_History);

   type Monitor is record
      Stats : Statistics;
      History  : History_Maps.Map;
      Start_Time  : Ada.Real_Time.Time := Ada.Real_Time.Time_First;
   end record;


end Training_Metrics;