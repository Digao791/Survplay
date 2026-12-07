with Survival; use Survival;

package Training_Metrics is

   subtype Counter is Long_Long_Integer range 0 .. Long_Long_Integer'Last;

   type Monitor is limited private;
   type Scope is (Overall, Recent);
   type Action_Counts is array (Action) of Counter;
   type Evaluation is record 
      Outcome : Run_Status := Running;
      End_Day : Positive := 1;
      Reward  : Integer := 0;
   end record;

   procedure Record_Episode 
      (  Data  : in out Monitor;
         Outcome  : Run_Status;
         End_Day  : Positive;
         Reward : Integer)
   with Pre => Outcome in Dead | Goal_Reached;

   procedure Record_Step
      (Data : in out Monitor;
       Choice  : Action;
       Exploring : Boolean);

   procedure Record_Evaluation 
      (Data : in out Monitor;
       Episode : Positive;
       Outcome : Run_Status;
       End_Day : Positive;
       Reward : Integer)
   with Pre => Outcome in Dead | Goal_Reached;

   -- Starts a new reporting interval. Overall numbers are not touched
   procedure Reset_Interval (Data : in out Monitor);

   procedure Record_Table_Size (Data : in out Monitor; Size : Natural);
   procedure Record_Learning 
      (Data : in out Monitor; TD_Error : Float ; Terminal : Boolean);

   function Episodes(Data : Monitor; Over : Scope := Overall) return Counter;
   function Wins  (Data : Monitor; Over : Scope := Overall) return Counter;
   function Deaths (Data   : Monitor; Over : Scope := Overall) return Counter;
   
   function Win_Rate (Data :  Monitor; Over : Scope := Overall) return Float;
   function Average_End_Day   (Data : Monitor; Over : Scope := Overall) return Float;
   function Average_Reward (Data : Monitor; Over : Scope := Overall) return Float;

   function Best_Reward (Data : Monitor; Over : Scope := Overall) return Integer;

   function Steps (Data : Monitor; Over : Scope := Overall) return Counter;
   function Average_Steps (Data : Monitor; Over : Scope := Overall) return Float;
   function Random_Choice_Rate (Data : Monitor; Over : Scope := Overall) return Float;
   function Action_Count (Data : Monitor; Choice : Action; Over : Scope := Overall) return Counter;
   function Action_Share (Data : Monitor; Choice : Action; Over : Scope := Overall) return Float;
   function Evaluations (Data : Monitor) return Counter;
   function Evaluation_Wins (Data : Monitor) return Counter;
   function First_Evaluation_Win (Data : Monitor) return Natural;
   function Last_Evaluation (Data : Monitor) return Evaluation;
   function Table_Size(Data : Monitor) return Natural;
   function New_States (Data : Monitor; Over : Scope := Overall) return Natural;
   function New_State_Rate (Data : Monitor ; Over : Scope := Overall) return Float;
   function Updates (Data : Monitor ; Over : Scope := Overall) return Counter;
   function Average_Abs_TD (Data : Monitor; Over : Scope := Overall) return Float;
   function Max_Abs_TD (Data : Monitor; Over : Scope := Overall) return Float;
   function Average_Terminal_TD (Data : Monitor; Over : Scope := Overall) return Float;

   private

   type Counters is record
      Episodes :  Counter := 0;
      Wins     :  Counter :=  0;
      Deaths   :  Counter  := 0;
      Total_Days  :  Counter  := 0;
      Total_Reward : Long_Long_Integer := 0;
      Best_Reward : Integer := Integer'First;
      Steps : Counter := 0;
      Random_Steps : Counter := 0;
      Action_Visits : Action_Counts := (others => 0);
      Updates  : Counter := 0;
      Abs_TD_Sum    : Long_Float := 0.0;       --  ordinary steps only
      Max_Abs_TD    : Float := 0.0;            --  ordinary steps only
      Terminal_Updates    : Counter := 0;
      Terminal_Abs_TD_Sum : Long_Float := 0.0;
   end record;

   type Evaluation_Stats is record
      Count :  Counter := 0;
      Wins  :  Counter := 0;
      First_Win   : Natural := 0;
      Last  : Evaluation;
   end record;

   type Monitor is limited record
      Total : Counters;
      Interval : Counters;
      Greedy : Evaluation_Stats;
      Table_Size  : Natural := 0;
      Interval_Start_Size : Natural := 0;
   end record;

end Training_Metrics;