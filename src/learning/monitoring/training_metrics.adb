package body Training_Metrics is 

   function Ratio (Numerator, Denominator : Long_Long_Integer) return Float is 
      (if Denominator = 0 then 0.0 else Float (Numerator) / Float (Denominator));

   function Ratio_F (Sum : Long_Float; Count : Long_Long_Integer) return Float is
      (if Count = 0 then 0.0 else Float (Sum / Long_Float (Count)));

   function Pick (Data : Monitor ; Over : Scope) return Counters 
      is (case Over is 
            when Overall => Data.Total,
            when Recent => Data.Interval);

   procedure Add_Episode 
      (T : in out Counters; Outcome: Run_Status; End_Day : Positive; Reward : Integer)
   is
   begin
      T.Episodes := T.Episodes + 1;
      T.Total_Days := T.Total_Days + Counter (End_Day);
      T.Total_Reward := T.Total_Reward + Long_Long_Integer (Reward);
      T.Best_Reward := Integer'Max(T.Best_Reward, Reward);

      case Outcome is
         when Goal_Reached => T.Wins := T.Wins + 1;
         when Dead         => T.Deaths := T.Deaths + 1;
         when Running      => null;
      end case;
   end Add_Episode;

   procedure Add_Step (T : in out Counters; Choice : Action; Exploring : Boolean)
   is
   begin
      T.Steps := T.Steps + 1;
      T.Action_Visits (Choice) := T.Action_Visits (Choice) + 1;
      if Exploring then
         T.Random_Steps := T.Random_Steps + 1;
      end if;
   end Add_Step;

   procedure Add_Learning (T : in out Counters; Magnitude : Float; Terminal : Boolean)
   is
   begin
      T.Updates := T.Updates + 1;
      if Terminal then
         T.Terminal_Updates := T.Terminal_Updates + 1;
         T.Terminal_Abs_TD_Sum := T.Terminal_Abs_TD_Sum + Long_Float (Magnitude);
      else
         T.Abs_TD_Sum := T.Abs_TD_Sum + Long_Float (Magnitude);
         T.Max_Abs_TD := Float'Max (T.Max_Abs_TD, Magnitude);
      end if;
   end Add_Learning;

   procedure Record_Episode (Data : in out Monitor; 
      Outcome : Run_Status; 
      End_Day : Positive;
      Reward  : Integer)
   is
   begin
      Add_Episode (Data.Total, Outcome, End_Day, Reward);
      Add_Episode (Data.Interval, Outcome, End_Day, Reward);
   end Record_Episode;

   procedure Record_Step (Data : in out Monitor; Choice : Action; Exploring : Boolean)
   is
   begin
      Add_Step (Data.Total, Choice, Exploring);
      Add_Step (Data.Interval, Choice, Exploring);
   end Record_Step;

   procedure Record_Evaluation (Data : in out Monitor;
      Episode : Positive; Outcome : Run_Status; 
      End_Day : Positive; Reward : Integer) 
   is
      G : Evaluation_Stats renames Data.Greedy;
   begin
      G.Count := G.Count + 1;
      if Outcome = Goal_Reached then
         G.Wins := G.Wins + 1;
         if G.First_Win = 0 then
            G.First_Win := Episode;
         end if;
      end if;
      G.Last := (Outcome => Outcome, End_Day => End_Day, Reward => Reward);
   end Record_Evaluation;

   procedure Record_Learning (Data : in out Monitor; TD_Error : Float; Terminal : Boolean)
   is
      Magnitude : constant Float := abs TD_Error;
   begin
      Add_Learning (Data.Total, Magnitude, Terminal);
      Add_Learning (Data.Interval, Magnitude, Terminal);
   end Record_Learning;

   procedure Reset_Interval (Data : in out Monitor) is 
      begin
         Data.Interval_Start_Size := Data.Table_Size; 
         Data.Interval := Counters'(others => <>);
      end Reset_Interval;

   procedure Record_Table_Size (Data : in out Monitor; Size : Natural) is
   begin
      Data.Table_Size := Size;
   end Record_Table_Size;

   function Episodes (Data : Monitor ; Over : Scope := Overall) return Counter is 
      (Pick (Data, Over).Episodes);
   function Wins     (Data : Monitor ; Over : Scope := Overall) return Counter is 
      (Pick (Data, Over).Wins);
   function Deaths   (Data : Monitor ; Over : Scope := Overall) return Counter is 
      (Pick (Data, Over).Deaths);
   function Win_Rate (Data : Monitor ; Over : Scope := Overall) return Float is       
      (100.0 * Ratio (Pick (Data, Over).Wins, Pick (Data, Over).Episodes));
   function Average_End_Day (Data : Monitor ; Over : Scope := Overall) return Float is 
      (Ratio ( Pick( Data, Over ).Total_Days, Pick (Data, Over).Episodes));
   function Average_Reward (Data : Monitor ; Over : Scope := Overall) return Float is 
      (Ratio ( Pick (Data, Over).Total_Reward,  Pick (Data, Over).Episodes));
   function Best_Reward (Data : Monitor ; Over : Scope := Overall) return Integer is 
      (Pick (Data, Over).Best_Reward);
   function Steps (Data : Monitor ; Over : Scope := Overall) return Counter is 
      (Pick (Data, Over).Steps);
   function Average_Steps (Data : Monitor ; Over : Scope := Overall) return Float is
      (Ratio (Pick (Data, Over).Steps, Pick (Data, Over).Episodes));
   function Random_Choice_Rate (Data : Monitor ; Over : Scope := Overall) return Float is 
      (100.0 * Ratio (Pick (Data, Over).Random_Steps, Pick (Data, Over).Steps));
   function Action_Count (Data : Monitor; Choice : Action; Over : Scope := Overall) return Counter is
      (Pick (Data, Over).Action_Visits (Choice));
   function Action_Share (Data : Monitor; Choice : Action; Over : Scope := Overall) return Float is
      (100.0 * Ratio (Pick (Data, Over).Action_Visits (Choice), Pick (Data, Over).Steps));
   function Evaluations (Data : Monitor) return Counter is (Data.Greedy.Count);
   function Evaluation_Wins (Data : Monitor) return Counter is (Data.Greedy.Wins);
   function First_Evaluation_Win (Data : Monitor) return Natural is (Data.Greedy.First_Win);
   function Last_Evaluation (Data : Monitor) return Evaluation is (Data.Greedy.Last);
   function Table_Size (Data : Monitor) return Natural is (Data.Table_Size);
   function New_States (Data : Monitor; Over : Scope := Overall) return Natural is
      (case Over is
         when Overall => Data.Table_Size,
         when Recent  => Data.Table_Size - Data.Interval_Start_Size);
   function New_State_Rate (Data : Monitor; Over : Scope := Overall) return Float is
      (1000.0 * Ratio (Long_Long_Integer (New_States (Data, Over)),
                       Pick (Data, Over).Steps));
   function Updates (Data : Monitor; Over : Scope := Overall) return Counter is
      (Pick (Data, Over).Updates);
   function Average_Abs_TD (Data : Monitor; Over : Scope := Overall) return Float is
      (Ratio_F (Pick (Data, Over).Abs_TD_Sum,
                Pick (Data, Over).Updates - Pick (Data, Over).Terminal_Updates));
 
   function Average_Terminal_TD
      (Data : Monitor; Over : Scope := Overall) return Float is
      (Ratio_F (Pick (Data, Over).Terminal_Abs_TD_Sum,
                Pick (Data, Over).Terminal_Updates));
 
   function Max_Abs_TD (Data : Monitor; Over : Scope := Overall) return Float is
      (Pick (Data, Over).Max_Abs_TD);

end Training_Metrics;