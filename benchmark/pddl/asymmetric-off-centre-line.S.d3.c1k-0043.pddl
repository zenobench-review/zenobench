(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 993)
         (= (citythreat city2) 178)
         (= (citythreat city3) 945)
         (= (citythreat city4) 658)
         (= (citythreat city5) 890)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 2029)
         (route city0 city1)
         (= (timeTerre city1 city0) 2029)
         (route city1 city0)
         (= (timeTerre city6 city1) 2668)
         (route city6 city1)
         (= (timeTerre city1 city6) 2668)
         (route city1 city6)
         (= (timeTerre city1 city2) 1601)
         (route city1 city2)
         (= (timeTerre city1 city3) 1583)
         (route city1 city3)
         (= (timeTerre city1 city4) 632)
         (route city1 city4)
         (= (timeTerre city1 city5) 1312)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 3512)
         (route city0 city2)
         (= (timeTerre city2 city0) 3512)
         (route city2 city0)
         (= (timeTerre city6 city2) 3916)
         (route city6 city2)
         (= (timeTerre city2 city6) 3916)
         (route city2 city6)
         (= (timeTerre city2 city1) 1601)
         (route city2 city1)
         (= (timeTerre city2 city3) 3184)
         (route city2 city3)
         (= (timeTerre city2 city4) 969)
         (route city2 city4)
         (= (timeTerre city2 city5) 289)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1017)
         (route city0 city3)
         (= (timeTerre city3 city0) 1017)
         (route city3 city0)
         (= (timeTerre city6 city3) 2008)
         (route city6 city3)
         (= (timeTerre city3 city6) 2008)
         (route city3 city6)
         (= (timeTerre city3 city1) 1583)
         (route city3 city1)
         (= (timeTerre city3 city2) 3184)
         (route city3 city2)
         (= (timeTerre city3 city4) 2215)
         (route city3 city4)
         (= (timeTerre city3 city5) 2895)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 2598)
         (route city0 city4)
         (= (timeTerre city4 city0) 2598)
         (route city4 city0)
         (= (timeTerre city6 city4) 3123)
         (route city6 city4)
         (= (timeTerre city4 city6) 3123)
         (route city4 city6)
         (= (timeTerre city4 city1) 632)
         (route city4 city1)
         (= (timeTerre city4 city2) 969)
         (route city4 city2)
         (= (timeTerre city4 city3) 2215)
         (route city4 city3)
         (= (timeTerre city4 city5) 680)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 3236)
         (route city0 city5)
         (= (timeTerre city5 city0) 3236)
         (route city5 city0)
         (= (timeTerre city6 city5) 3671)
         (route city6 city5)
         (= (timeTerre city5 city6) 3671)
         (route city5 city6)
         (= (timeTerre city5 city1) 1312)
         (route city5 city1)
         (= (timeTerre city5 city2) 289)
         (route city5 city2)
         (= (timeTerre city5 city3) 2895)
         (route city5 city3)
         (= (timeTerre city5 city4) 680)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at plane1 city6)
         (at plane2 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 2029 3512 1017 2598 3236 
; Durations (C_G side) : 
; 2668 3916 2008 3123 3671 
; Costs : 
; 993 178 945 658 890 
; Central flights : 
; 0 1601 1583 632 1312 
; 1601 0 3184 969 289 
; 1583 3184 0 2215 2895 
; 632 969 2215 0 680 
; 1312 289 2895 680 0 