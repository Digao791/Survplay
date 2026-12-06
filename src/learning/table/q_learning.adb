package body Q_Learning is
   Learning_Rate : constant Float := 0.1;
   Discount      : constant Float := 0.99;

   function Hunger_Band (Hunger : Natural) return Hunger_Index is
      (Hunger * Hunger_Level_Count / Survival.Fatal_Hunger);

   function Best_Action 
      (Table   : Q_Table;
       State   : Experience.Observation) return Action
   is
      Best  : Action := Action'First;
   begin
      for Choice in Action loop
         if (Table.Scores(State.Day, Hunger_Band(State.Hunger), State.Food, Choice)
               > Table.Scores(State.Day, Hunger_Band(State.Hunger), State.Food, Best)) then
               Best := Choice;
         end if;
      end loop;
      return Best;
   end Best_Action;

   procedure Update 
      (Table   : in out Q_Table;
       Turn    : Experience.Transition) 
   is
      Current_Value : Float renames Table.Scores
         (Turn.Before.Day, Hunger_Band (Turn.Before.Hunger), Turn.Before.Food, Turn.Choice);
      Target : Float := Float (Turn.Reward);
   begin
      if Turn.Outcome in Survival.Running then 
         declare
            Next_Action : constant Survival.Action :=
               Best_Action (Table, Turn.After);
         begin
            Target := Target + Discount * Table.Scores
               (Turn.After.Day, Hunger_Band(Turn.After.Hunger), Turn.After.Food, Next_Action);
         end;
      end if;
      Current_Value := Current_Value + Learning_Rate * (Target - Current_Value);
   end Update;
end Q_Learning;   