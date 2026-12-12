(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 115)
         (= (citythreat city2) 948)
         (= (citythreat city3) 935)
         (= (citythreat city4) 350)
         (= (citythreat city5) 878)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1730)
         (route city0 city1)
         (= (timeTerre city1 city0) 1730)
         (route city1 city0)
         (= (timeTerre city6 city1) 1730)
         (route city6 city1)
         (= (timeTerre city1 city6) 1730)
         (route city1 city6)
         (= (timeTerre city1 city2) 1535)
         (route city1 city2)
         (= (timeTerre city1 city3) 4802)
         (route city1 city3)
         (= (timeTerre city1 city4) 2636)
         (route city1 city4)
         (= (timeTerre city1 city5) 13)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 3112)
         (route city0 city2)
         (= (timeTerre city2 city0) 3112)
         (route city2 city0)
         (= (timeTerre city6 city2) 3112)
         (route city6 city2)
         (= (timeTerre city2 city6) 3112)
         (route city2 city6)
         (= (timeTerre city2 city1) 1535)
         (route city2 city1)
         (= (timeTerre city2 city3) 6337)
         (route city2 city3)
         (= (timeTerre city2 city4) 4171)
         (route city2 city4)
         (= (timeTerre city2 city5) 1522)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 3534)
         (route city0 city3)
         (= (timeTerre city3 city0) 3534)
         (route city3 city0)
         (= (timeTerre city6 city3) 3534)
         (route city6 city3)
         (= (timeTerre city3 city6) 3534)
         (route city3 city6)
         (= (timeTerre city3 city1) 4802)
         (route city3 city1)
         (= (timeTerre city3 city2) 6337)
         (route city3 city2)
         (= (timeTerre city3 city4) 2166)
         (route city3 city4)
         (= (timeTerre city3 city5) 4815)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1581)
         (route city0 city4)
         (= (timeTerre city4 city0) 1581)
         (route city4 city0)
         (= (timeTerre city6 city4) 1581)
         (route city6 city4)
         (= (timeTerre city4 city6) 1581)
         (route city4 city6)
         (= (timeTerre city4 city1) 2636)
         (route city4 city1)
         (= (timeTerre city4 city2) 4171)
         (route city4 city2)
         (= (timeTerre city4 city3) 2166)
         (route city4 city3)
         (= (timeTerre city4 city5) 2649)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1741)
         (route city0 city5)
         (= (timeTerre city5 city0) 1741)
         (route city5 city0)
         (= (timeTerre city6 city5) 1741)
         (route city6 city5)
         (= (timeTerre city5 city6) 1741)
         (route city5 city6)
         (= (timeTerre city5 city1) 13)
         (route city5 city1)
         (= (timeTerre city5 city2) 1522)
         (route city5 city2)
         (= (timeTerre city5 city3) 4815)
         (route city5 city3)
         (= (timeTerre city5 city4) 2649)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         (at plane4 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 1730 3112 3534 1581 1741 
; Costs : 
; 115 948 935 350 878 
; Central flights : 
; 0 1535 4802 2636 13 
; 1535 0 6337 4171 1522 
; 4802 6337 0 2166 4815 
; 2636 4171 2166 0 2649 
; 13 1522 4815 2649 0 