(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 10)
         (= (citythreat city2) 7)
         (= (citythreat city3) 9)
         (= (citythreat city4) 3)
         (= (citythreat city5) 9)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 168)
         (route city0 city1)
         (= (timeTerre city1 city0) 168)
         (route city1 city0)
         (= (timeTerre city6 city1) 168)
         (route city6 city1)
         (= (timeTerre city1 city6) 168)
         (route city1 city6)
         (= (timeTerre city1 city2) 79)
         (route city1 city2)
         (= (timeTerre city1 city3) 62)
         (route city1 city3)
         (= (timeTerre city1 city4) 66)
         (route city1 city4)
         (= (timeTerre city1 city5) 8)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 115)
         (route city0 city2)
         (= (timeTerre city2 city0) 115)
         (route city2 city0)
         (= (timeTerre city6 city2) 115)
         (route city6 city2)
         (= (timeTerre city2 city6) 115)
         (route city2 city6)
         (= (timeTerre city2 city1) 79)
         (route city2 city1)
         (= (timeTerre city2 city3) 17)
         (route city2 city3)
         (= (timeTerre city2 city4) 13)
         (route city2 city4)
         (= (timeTerre city2 city5) 71)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 124)
         (route city0 city3)
         (= (timeTerre city3 city0) 124)
         (route city3 city0)
         (= (timeTerre city6 city3) 124)
         (route city6 city3)
         (= (timeTerre city3 city6) 124)
         (route city3 city6)
         (= (timeTerre city3 city1) 62)
         (route city3 city1)
         (= (timeTerre city3 city2) 17)
         (route city3 city2)
         (= (timeTerre city3 city4) 4)
         (route city3 city4)
         (= (timeTerre city3 city5) 54)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 121)
         (route city0 city4)
         (= (timeTerre city4 city0) 121)
         (route city4 city0)
         (= (timeTerre city6 city4) 121)
         (route city6 city4)
         (= (timeTerre city4 city6) 121)
         (route city4 city6)
         (= (timeTerre city4 city1) 66)
         (route city4 city1)
         (= (timeTerre city4 city2) 13)
         (route city4 city2)
         (= (timeTerre city4 city3) 4)
         (route city4 city3)
         (= (timeTerre city4 city5) 58)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 162)
         (route city0 city5)
         (= (timeTerre city5 city0) 162)
         (route city5 city0)
         (= (timeTerre city6 city5) 162)
         (route city6 city5)
         (= (timeTerre city5 city6) 162)
         (route city5 city6)
         (= (timeTerre city5 city1) 8)
         (route city5 city1)
         (= (timeTerre city5 city2) 71)
         (route city5 city2)
         (= (timeTerre city5 city3) 54)
         (route city5 city3)
         (= (timeTerre city5 city4) 58)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         (at plane4 city6)
         (at plane5 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 168 115 124 121 162 
; Costs : 
; 10 7 9 3 9 
; Central flights : 
; 0 79 62 66 8 
; 79 0 17 13 71 
; 62 17 0 4 54 
; 66 13 4 0 58 
; 8 71 54 58 0 