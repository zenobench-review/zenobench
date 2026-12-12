(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 266)
         (= (citythreat city2) 282)
         (= (citythreat city3) 895)
         (= (citythreat city4) 212)
         (= (citythreat city5) 534)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1393)
         (route city0 city1)
         (= (timeTerre city1 city0) 1393)
         (route city1 city0)
         (= (timeTerre city6 city1) 1892)
         (route city6 city1)
         (= (timeTerre city1 city6) 1892)
         (route city1 city6)
         (= (timeTerre city1 city2) 732)
         (route city1 city2)
         (= (timeTerre city1 city3) 182)
         (route city1 city3)
         (= (timeTerre city1 city4) 1815)
         (route city1 city4)
         (= (timeTerre city1 city5) 487)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1051)
         (route city0 city2)
         (= (timeTerre city2 city0) 1051)
         (route city2 city0)
         (= (timeTerre city6 city2) 2623)
         (route city6 city2)
         (= (timeTerre city2 city6) 2623)
         (route city2 city6)
         (= (timeTerre city2 city1) 732)
         (route city2 city1)
         (= (timeTerre city2 city3) 757)
         (route city2 city3)
         (= (timeTerre city2 city4) 2373)
         (route city2 city4)
         (= (timeTerre city2 city5) 321)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1266)
         (route city0 city3)
         (= (timeTerre city3 city0) 1266)
         (route city3 city0)
         (= (timeTerre city6 city3) 1894)
         (route city6 city3)
         (= (timeTerre city3 city6) 1894)
         (route city3 city6)
         (= (timeTerre city3 city1) 182)
         (route city3 city1)
         (= (timeTerre city3 city2) 757)
         (route city3 city2)
         (= (timeTerre city3 city4) 1683)
         (route city3 city4)
         (= (timeTerre city3 city5) 577)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 2191)
         (route city0 city4)
         (= (timeTerre city4 city0) 2191)
         (route city4 city0)
         (= (timeTerre city6 city4) 1458)
         (route city6 city4)
         (= (timeTerre city4 city6) 1458)
         (route city4 city6)
         (= (timeTerre city4 city1) 1815)
         (route city4 city1)
         (= (timeTerre city4 city2) 2373)
         (route city4 city2)
         (= (timeTerre city4 city3) 1683)
         (route city4 city3)
         (= (timeTerre city4 city5) 2258)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1289)
         (route city0 city5)
         (= (timeTerre city5 city0) 1289)
         (route city5 city0)
         (= (timeTerre city6 city5) 2357)
         (route city6 city5)
         (= (timeTerre city5 city6) 2357)
         (route city5 city6)
         (= (timeTerre city5 city1) 487)
         (route city5 city1)
         (= (timeTerre city5 city2) 321)
         (route city5 city2)
         (= (timeTerre city5 city3) 577)
         (route city5 city3)
         (= (timeTerre city5 city4) 2258)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at plane1 city6)
         (at plane2 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1393 1051 1266 2191 1289 
; Durations (C_G side) : 
; 1892 2623 1894 1458 2357 
; Costs : 
; 266 282 895 212 534 
; Central flights : 
; 0 732 182 1815 487 
; 732 0 757 2373 321 
; 182 757 0 1683 577 
; 1815 2373 1683 0 2258 
; 487 321 577 2258 0 