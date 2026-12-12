(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 735)
         (= (citythreat city2) 657)
         (= (citythreat city3) 202)
         (= (citythreat city4) 644)
         (= (citythreat city5) 964)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 2975)
         (route city0 city1)
         (= (timeTerre city1 city0) 2975)
         (route city1 city0)
         (= (timeTerre city6 city1) 2975)
         (route city6 city1)
         (= (timeTerre city1 city6) 2975)
         (route city1 city6)
         (= (timeTerre city1 city2) 2977)
         (route city1 city2)
         (= (timeTerre city1 city3) 5295)
         (route city1 city3)
         (= (timeTerre city1 city4) 3853)
         (route city1 city4)
         (= (timeTerre city1 city5) 6554)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1015)
         (route city0 city2)
         (= (timeTerre city2 city0) 1015)
         (route city2 city0)
         (= (timeTerre city6 city2) 1015)
         (route city6 city2)
         (= (timeTerre city2 city6) 1015)
         (route city2 city6)
         (= (timeTerre city2 city1) 2977)
         (route city2 city1)
         (= (timeTerre city2 city3) 2318)
         (route city2 city3)
         (= (timeTerre city2 city4) 876)
         (route city2 city4)
         (= (timeTerre city2 city5) 3577)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 2686)
         (route city0 city3)
         (= (timeTerre city3 city0) 2686)
         (route city3 city0)
         (= (timeTerre city6 city3) 2686)
         (route city6 city3)
         (= (timeTerre city3 city6) 2686)
         (route city3 city6)
         (= (timeTerre city3 city1) 5295)
         (route city3 city1)
         (= (timeTerre city3 city2) 2318)
         (route city3 city2)
         (= (timeTerre city3 city4) 1442)
         (route city3 city4)
         (= (timeTerre city3 city5) 1259)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1451)
         (route city0 city4)
         (= (timeTerre city4 city0) 1451)
         (route city4 city0)
         (= (timeTerre city6 city4) 1451)
         (route city6 city4)
         (= (timeTerre city4 city6) 1451)
         (route city4 city6)
         (= (timeTerre city4 city1) 3853)
         (route city4 city1)
         (= (timeTerre city4 city2) 876)
         (route city4 city2)
         (= (timeTerre city4 city3) 1442)
         (route city4 city3)
         (= (timeTerre city4 city5) 2701)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 3883)
         (route city0 city5)
         (= (timeTerre city5 city0) 3883)
         (route city5 city0)
         (= (timeTerre city6 city5) 3883)
         (route city6 city5)
         (= (timeTerre city5 city6) 3883)
         (route city5 city6)
         (= (timeTerre city5 city1) 6554)
         (route city5 city1)
         (= (timeTerre city5 city2) 3577)
         (route city5 city2)
         (= (timeTerre city5 city3) 1259)
         (route city5 city3)
         (= (timeTerre city5 city4) 2701)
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

; Durations : 
; 2975 1015 2686 1451 3883 
; Costs : 
; 735 657 202 644 964 
; Central flights : 
; 0 2977 5295 3853 6554 
; 2977 0 2318 876 3577 
; 5295 2318 0 1442 1259 
; 3853 876 1442 0 2701 
; 6554 3577 1259 2701 0 