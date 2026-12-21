using { /Verse.org/Simulation }
using { /Verse.org/SceneGraph }
using { /Verse.org/Input }
using { /Fortnite.com/Input/Character }
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /UnrealEngine.com/Temporary/SpatialMath }

# 20 x 20 x 12 solid samples, padded by air. Strides 1, 22, 484. Match PlaceDigSurface.
# One shared lattice. Nodes store solid samples and the cell starting at that node.
dig_sample := class:
    var Solid : logic = false
    var Mask : int = 0
    var Surface : ?entity = false

dig_site_device := class(creative_device):
    @editable CutRadiusCm : float = 70.0
    @editable ReachCm : float = 500.0
    @editable RepeatSeconds : float = 0.2
    var Nodes : []dig_sample = array{}
    var Root : ?entity = false
    var Ready : logic = false

    OnBegin<override>()<suspends>:void =
        if (World := GetSimulationEntity[]):
            set Root = option{World}
        else:
            Print("Dig site: missing simulation entity")
            return
        for (Z := 0..13):
            Layer := for (Y := 0..21, X := 0..21) {
                N := dig_sample{}
                if (X > 0, X < 21, Y > 0, Y < 21, Z > 0, Z < 13):
                    set N.Solid = true
                N
            }
            set Nodes += Layer
            Sleep(0.0)
        for (Z := 0..12, Y := 0..20):
            for (X := 0..20):
                Refresh(X,Y,Z)
            if (Mod[Y,4] = 3):
                Sleep(0.0)
        set Ready = true
        GetPlayspace().PlayerAddedEvent().Subscribe(JoinSite)
        for (P : GetPlayspace().GetPlayers()):
            JoinSite(P)
        Print("Dig site ready: east platform")

    JoinSite(P:player):void =
        spawn{WatchSite(P)}
        spawn{WatchPortals(P)}

    NearSite(P:player)<transacts>:logic =
        if (F := P.GetFortCharacter[], F.IsActive[]):
            V := F.GetTransform().Translation
            if (Abs(V.X-20000.0) < 1550.0, Abs(V.Y) < 1550.0, V.Z > 800.0, V.Z < 3000.0):
                return true
        false

    WatchSite(P:player)<suspends>:void =
        loop:
            if (not P.IsActive[]):
                return
            if (NearSite(P)?, Keys := GetPlayerInput[P]):
                # Prison HUD already supplies RangedWeaponMapping for Reload.
                Fire := Keys.GetInputEvents(WeaponPrimary)
                race:
                    loop:
                        Sleep(0.25)
                        if (not NearSite(P)?):
                            break
                    loop:
                        Fire.BeginDetectEvent.Await()
                        race:
                            block:
                                Fire.EndDetectEvent.Await()
                                Sleep(0.0)
                            loop:
                                if (NearSite(P)?):
                                    Dig(P)
                                Sleep(Max(0.1,RepeatSeconds))
            Sleep(0.25)

    Dig(P:player):void =
        if (Ready?, F := P.GetFortCharacter[], Steps := Floor[Min(ReachCm,1200.0)/8.0]):
            Eye := F.GetViewLocation() - vector3{X:=19181.0,Y:=-819.0,Z:=965.0}
            Aim := F.GetViewRotation().GetLocalForward()
            # Use the actual surface when collision is available. During mesh swaps
            # use the occupancy samples so holding fire continues through fresh cuts.
            if (World := Root?):
                StartView := F.GetViewLocation()
                Ray := Aim * Clamp(ReachCm,0.0,1200.0)
                Contact := DigContact(World,Nodes,StartView.X,StartView.Y,StartView.Z,Ray.X,Ray.Y,Ray.Z)
                if (Travel := Contact?):
                    Point := Eye + Aim * Travel
                    if (CX := Round[Point.X/78.0], CY := Round[Point.Y/78.0], CZ := Round[Point.Z/70.0]):
                        Carve(Point,CX,CY,CZ)
                        return
            for (I := 0..Steps):
                Hit := Eye + Aim * (8.0 * I)
                if (X := Round[Hit.X/78.0], Y := Round[Hit.Y/78.0], Z := Round[Hit.Z/70.0], X > 0, X < 21, Y > 0, Y < 21, Z > 0, Z < 13, Nodes[X+22*Y+484*Z].Solid?):
                    Carve(Hit,X,Y,Z)
                    return

    Carve(Hit:vector3,CX:int,CY:int,CZ:int):void =
        R := Clamp(CutRadiusCm,66.0,135.0)
        var Dirty : [int]logic = map{}
        var Nearest : int = -1
        var Best : float = 110.0*110.0
        for (Z := Max(1,CZ-2)..Min(12,CZ+2), Y := Max(1,CY-2)..Min(20,CY+2), X := Max(1,CX-2)..Min(20,CX+2)):
            K := X+22*Y+484*Z
            if (N := Nodes[K], N.Solid?):
                D2 := DistanceSquared(Hit,vector3{X:=78.0*X,Y:=78.0*Y,Z:=70.0*Z})
                if (D2 < Best):
                    set Nearest = K
                    set Best = D2
                if (D2 <= R*R):
                    set N.Solid = false
                    for (Delta : array{0,1,22,23,484,485,506,507}):
                        if (set Dirty[K-Delta] = true) {}
        # A thin diagonal face can be just beyond the brush radius from all corners.
        if (Dirty.Length = 0, Corner := Nodes[Nearest], Corner.Solid?):
            set Corner.Solid = false
            for (Delta : array{0,1,22,23,484,485,506,507}):
                if (set Dirty[Nearest-Delta] = true) {}
        for (K -> Flag : Dirty):
            if (X := Mod[K,22], Y := Mod[Quotient[K,22],22], Z := Quotient[K,484]):
                Refresh(X,Y,Z)

    Refresh(X:int,Y:int,Z:int):void =
        K := X+22*Y+484*Z
        if (N := Nodes[K], World := Root?):
            var Bits : int = 0
            var Weight : int = 1
            for (Delta : array{0,1,23,22,484,485,507,506}):
                if (Nodes[K+Delta].Solid?):
                    set Bits += Weight
                set Weight *= 2
            if (N.Mask = Bits):
                return
            set N.Mask = Bits
            if (Old := N.Surface?):
                Old.RemoveFromParent()
                set N.Surface = false
            if (Bits > 0, Bits < 255):
                E := entity{}
                Id := if (Z = 12) then Bits+254 else Bits
                Part := DigPiece(E,Id)
                E.AddComponents(array{Part})
                World.AddEntities(array{E})
                PlaceDigSurface(E,X,Y,Z)
                set N.Surface = option{E}



    # Entry at the blue yard. Both the permanent landing and the lower bedrock have exits.
    WatchPortals(P:player)<suspends>:void =
        loop:
            Sleep(0.1)
            if (not P.IsActive[]):
                return
            if (F := P.GetFortCharacter[], F.IsActive[]):
                V := F.GetTransform().Translation
                if (Abs(V.X + 6020.0) <= 80.0, Abs(V.Y + 3230.0) <= 87.0, V.Z >= 90.0, V.Z < 315.0):
                    if (F.TeleportTo[vector3{X:=20930.0,Y:=0.0,Z:=1950.0}, MakeRotationFromYawPitchRollDegrees(180.0,0.0,0.0)]):
                        Sleep(1.0)
                else if (Abs(V.Y) <= 82.0):
                    Upper := logic{Abs(V.X - 21250.0) <= 80.0, V.Z >= 1835.0, V.Z < 2065.0}
                    Lower := logic{Abs(V.X - 20885.0) <= 86.0, V.Z >= 995.0, V.Z < 1225.0}
                    if (Upper? or Lower?):
                        if (F.TeleportTo[vector3{X:=-5760.0,Y:=-3200.0,Z:=207.0}, MakeRotationFromYawPitchRollDegrees(-90.0,0.0,0.0)]):
                            Sleep(1.0)
