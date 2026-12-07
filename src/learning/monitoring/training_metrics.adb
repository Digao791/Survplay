package body Training_Metrics is 


   function Ratio (Numerator, Denominator : Long_Long_Integer) return Float is 
      (if Denominator = 0 then 0.0 else Float (Numerator) / Float (Denominator));

   procedure Record_Episode (Data : in out Monitor; 
      Outcome : Run_Status; 
      End_Day : Positive;
      Reward  : Integer)
   is
      T : Counters renames Data.Total;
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
 
   end Record_Episode;

   procedure Record_Step (Data : in out Monitor; Choice : Action; Exploring : Boolean)
   is
      T : Counters renames Data.Total;
   begin
      T.Steps := T.Steps + 1;
      T.Action_Visits (Choice) := T.Action_Visits (Choice) + 1;
      if Exploring then
         T.Random_Steps := T.Random_Steps + 1;
      end if;
   end Record_Step;

   function Episodes (Data : Monitor) return Counter is (Data.Total.Episodes);
   function Wins     (Data : Monitor) return Counter is (Data.Total.Wins);
   function Deaths   (Data : Monitor) return Counter is (Data.Total.Deaths);
   function Win_Rate (Data : Monitor) return Float is       
      (100.0 * Ratio (Data.Total.Wins, Data.Total.Episodes));
   function Average_End_Day (Data : Monitor) return Float is 
      (Ratio (Data.Total.Total_Days, Data.Total.Episodes));
   function Average_Reward (Data : Monitor) return Float is 
      (Ratio (Data.Total.Total_Reward,  Data.Total.Episodes));
   function Best_Reward (Data : Monitor) return Integer is (Data.Total.Best_Reward);
   function Steps (Data : Monitor) return Counter is (Data.Total.Steps);
   function Average_Steps (Data : Monitor) return Float is
      (Ratio (Data.Total.Steps, Data.Total.Episodes));
   function Random_Choice_Rate (Data : Monitor) return Float is 
      (100.0 * Ratio (Data.Total.Random_Steps, Data.Total.Steps));
   function Action_Count (Data : Monitor; Choice : Action) return Counter is
      (Data.Total.Action_Visits (Choice));
   function Action_Share (Data : Monitor; Choice : Action) return Float is
      (100.0 * Ratio (Data.Total.Action_Visits (Choice), Data.Total.Steps));


end Training_Metrics;