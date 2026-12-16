with Survival;
package body Survival is

   use type Grid.Position;
   use type Grid.Tile;

   function Day (State : Game_State) return Positive is (State.Current_Day);
   function Hunger (State : Game_State) return Natural is (State.Hunger_Level);
   function Status (State : Game_State) return Run_Status is (State.Current_Status);
   function Food (State : Game_State) return Natural is (State.Food_Stock);
   
   function Fruits (State : Game_State) return Fruit_Flags is
      Result : Fruit_Flags;
   begin
      for Bush in Grid.Bush_Index loop
         Result (Bush) := Bush <= Grid.Get_Bushes_Count and then State.Regrow_In (Bush) = 0;
      end loop;
      return Result;
   end Fruits;


   function Player_Position (State : Game_State) return Grid.Position is
      (State.Location);
   function Tick (State : Game_State) return Day_Tick is (State.Current_Tick);
   
   function Tile_At (State : Game_State; Position : Grid.Position) return Grid.Tile 
   is
      Terrain : constant Grid.Tile := Grid.Tile_At (Position);
   begin
      if Terrain = Grid.Food and then State.Regrow_In (Grid.Bush_Of (Position)) > 0 then
         return Grid.Ground;
      end if;
      return Terrain;
   end Tile_At;

   procedure Move_Player 
      (State : in out Game_State;  Toward : Grid.Direction)
   is
      Destination : constant Grid.Position := 
         Grid.Move (State.Location, Toward);
   begin
      if Destination = State.Location then
         return;
      end if;

      State.Location := Destination;

      if Tile_At (State, Destination) = Grid.Food and then
          State.Food_Stock <= Food_Capacity - Rations_Per_Pickup
      then
         State.Food_Stock := State.Food_Stock + Rations_Per_Pickup;
         State.Regrow_In (Grid.Bush_Of (Destination)) := Food_Regrow_Days;
      end if;
   end Move_Player;

      -- Called once per new day: every picked bush is one day closer to fruit
   procedure Grow_Bushes (State : in out Game_State) is
   begin
      for Days_Left of State.Regrow_In loop
         if Days_Left > 0 then
            Days_Left := Days_Left - 1;
         end if;
      end loop;
   end Grow_Bushes;

   procedure Eat_Food (State : in out Game_State) is
   begin
      if State.Food_Stock > 0 then
         State.Food_Stock := State.Food_Stock - 1;
         State.Hunger_Level :=
         Natural'Max (0, State.Hunger_Level - Hunger_Relief);
      end if;
   end Eat_Food;

   procedure Step (State : in out Game_State; Choice : Action) is
   begin
      if State.Current_Status /= Running then
         return;
      end if;

      case Choice is
         when Wait => null;
         when Eat => Eat_Food (State);
         when Move_North => Move_Player (State, Grid.North);
         when Move_South => Move_Player (State, Grid.South);
         when Move_West  => Move_Player (State, Grid.West);
         when Move_East  => Move_Player (State, Grid.East);
      end case;

      if State.Current_Tick < Day_Tick'Last then
         State.Current_Tick := State.Current_Tick + 1;
         return;
      end if;
      State.Hunger_Level := State.Hunger_Level + Hunger_Per_Day;

      if State.Hunger_Level >= Fatal_Hunger then
         State.Current_Status := Dead;
      elsif State.Current_Day = Survival_Goal then
         State.Current_Status := Goal_Reached;
      else
         State.Current_Day := State.Current_Day + 1;
         State.Current_Tick := Day_Tick'First;
         Grow_Bushes (State);
      end if;

   end Step;
   
end Survival;