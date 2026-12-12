(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 613)
         (= (citythreat city2) 840)
         (= (citythreat city3) 311)
         (= (citythreat city4) 796)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 2005)
         (route city0 city1)
         (= (timeTerre city1 city0) 2005)
         (route city1 city0)
         (= (timeTerre city5 city1) 1112)
         (route city5 city1)
         (= (timeTerre city1 city5) 1112)
         (route city1 city5)
         (= (timeTerre city1 city2) 1555)
         (route city1 city2)
         (= (timeTerre city1 city3) 578)
         (route city1 city3)
         (= (timeTerre city1 city4) 360)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 1076)
         (route city0 city2)
         (= (timeTerre city2 city0) 1076)
         (route city2 city0)
         (= (timeTerre city5 city2) 2667)
         (route city5 city2)
         (= (timeTerre city2 city5) 2667)
         (route city2 city5)
         (= (timeTerre city2 city1) 1555)
         (route city2 city1)
         (= (timeTerre city2 city3) 1294)
         (route city2 city3)
         (= (timeTerre city2 city4) 1624)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 1480)
         (route city0 city3)
         (= (timeTerre city3 city0) 1480)
         (route city3 city0)
         (= (timeTerre city5 city3) 1526)
         (route city5 city3)
         (= (timeTerre city3 city5) 1526)
         (route city3 city5)
         (= (timeTerre city3 city1) 578)
         (route city3 city1)
         (= (timeTerre city3 city2) 1294)
         (route city3 city2)
         (= (timeTerre city3 city4) 903)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 2239)
         (route city0 city4)
         (= (timeTerre city4 city0) 2239)
         (route city4 city0)
         (= (timeTerre city5 city4) 1147)
         (route city5 city4)
         (= (timeTerre city4 city5) 1147)
         (route city4 city5)
         (= (timeTerre city4 city1) 360)
         (route city4 city1)
         (= (timeTerre city4 city2) 1624)
         (route city4 city2)
         (= (timeTerre city4 city3) 903)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 2005 1076 1480 2239 
; Durations (C_G side) : 
; 1112 2667 1526 1147 
; Costs : 
; 613 840 311 796 
; Central flights : 
; 0 1555 578 360 
; 1555 0 1294 1624 
; 578 1294 0 903 
; 360 1624 903 0 